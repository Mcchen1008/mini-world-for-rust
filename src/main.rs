//! `miniworld` — the engine executable.
//!
//! ```
//! miniworld                       # desktop window (needs a display), frames as fast as they render
//! miniworld --headless            # boot the full script stack and run 30 frames
//! miniworld --headless --frames 120 --screenshot out.png
//! miniworld --assets ../assets --data ./data --size 960x540 --max-fps 30
//! ```
//!
//! `--max-fps` caps the frame rate of a window; 0 (the default) means no cap.
//! The simulation always steps 30 times per second (the `iworld.cfg` setting)
//! whatever the frame rate, and `--headless` simulates exactly those 30 frames
//! per second of game time.

use std::path::PathBuf;
use std::time::Instant;

use miniworld_engine::platform::{default_dirs, desktop, display_available, headless::HeadlessHost, RenderMode};
use miniworld_engine::ogre::app::App;
use miniworld_engine::platform::Automation;
use miniworld_engine::platform::RunInfo;

/// Simulation frames per second of `--headless` (and of `--max-fps 0` there).
const HEADLESS_FPS: i32 = 30;

/// Command line options (mirrors the Android intent extras the Java host read).
#[derive(Debug)]
struct Options {
    headless: bool,
    /// `--frames`: stop after N frames (headless default: 30; 0 = no limit).
    frames: Option<u64>,
    /// `--max-fps`: frame rate cap of a window, 0 = none (the default in a
    /// window); the simulated frame rate of `--headless` (default 30).
    max_fps: i32,
    size: (u32, u32),
    assets: Option<PathBuf>,
    data: Option<PathBuf>,
    screenshot: Option<PathBuf>,
    shot_every: u64,
    quiet: bool,
    quit_on_esc: bool,
    /// Window pixel positions to click (headless testing; `frame:X,Y` or `X,Y`).
    clicks: Vec<miniworld_engine::platform::Click>,
    /// Lua snippets to run after the boot (`--lua CODE`, repeatable).
    lua: Vec<String>,
    /// Lua snippets to run after the frame loop (`--lua-after CODE`, repeatable).
    lua_after: Vec<String>,
    /// Key holds for movement testing (`--keys w:200-260`, repeatable).
    keys: Vec<miniworld_engine::platform::KeyHold>,
    /// Lua run at a frame (`--lua-at F:CODE`, repeatable).
    lua_at: Vec<(u64, String)>,
    /// `--render auto|gpu|cpu`: who rasterises the window's frames.
    render: RenderMode,
    /// `--vsync`: present at the display's refresh rate (off: uncapped).
    vsync: bool,
}

/// Value following option `i` in `args`.
fn value<'a>(args: &'a [String], i: usize, name: &str) -> Result<&'a str, String> {
    args.get(i + 1).map(String::as_str).ok_or_else(|| format!("{} needs a value", name))
}

fn parse(args: &[String]) -> Result<Options, String> {
    let (mut assets, mut data) = default_dirs();
    // `--max-fps` given? Otherwise a window renders uncapped and --headless simulates 30 fps
    let mut max_fps: Option<i32> = None;
    let mut o = Options { headless: false, frames: None, max_fps: 0, size: (1280, 720), assets: None, data: None, screenshot: None, shot_every: 0, quiet: false, quit_on_esc: false, clicks: Vec::new(), lua: Vec::new(), lua_after: Vec::new(), keys: Vec::new(), lua_at: Vec::new(), render: RenderMode::Auto, vsync: false };
    let mut i = 0;
    while i < args.len() {
        let a = args[i].as_str();
        match a {
            "--headless" => o.headless = true,
            "--quiet" => o.quiet = true,
            "--lua" | "--eval" => {
                o.lua.push(value(args, i, a)?.to_string());
                i += 1;
            }
            "--lua-after" => {
                o.lua_after.push(value(args, i, a)?.to_string());
                i += 1;
            }
            "--keys" => {
                let v = value(args, i, a)?.to_string();
                i += 1;
                // `w:200-260` — hold key `w` from frame 200 to 260
                let (key, range) = v.split_once(':').ok_or("keys: use KEY:FROM-TO")?;
                let (from, to) = range.split_once('-').ok_or("keys: use KEY:FROM-TO")?;
                o.keys.push(miniworld_engine::platform::KeyHold { key: key.trim().to_ascii_lowercase(), from: from.parse().map_err(|_| "keys: bad from")?, to: to.parse().map_err(|_| "keys: bad to")? });
            }
            "--lua-at" => {
                let v = value(args, i, a)?.to_string();
                i += 1;
                // `200:CODE` — run CODE when frame 200 begins
                let (f, code) = v.split_once(':').ok_or("lua-at: use FRAME:CODE")?;
                o.lua_at.push((f.trim().parse().map_err(|_| "lua-at: bad frame")?, code.to_string()));
            }
            "--click" => {
                let v = value(args, i, a)?.to_string();
                i += 1;
                let (frame, xy) = match v.split_once(':') {
                    Some((f, xy)) => (f.parse().map_err(|_| "click: bad frame")?, xy),
                    None => (20, v.as_str()),
                };
                let (x, y) = xy.split_once(',').ok_or("click: use X,Y")?;
                o.clicks.push(miniworld_engine::platform::Click { frame, x: x.parse().map_err(|_| "click: bad x")?, y: y.parse().map_err(|_| "click: bad y")? });
            }
            "--quit-on-esc" => o.quit_on_esc = true,
            "--vsync" => o.vsync = true,
            "--no-vsync" => o.vsync = false,
            "--render" => {
                let v = value(args, i, a)?;
                o.render = RenderMode::parse(v).ok_or("render: auto, gpu or cpu")?;
                i += 1;
            }
            "--help" | "-h" => return Err(String::new()),
            "--frames" | "--max-fps" | "--size" | "--screen" | "--assets" | "--data" | "--screenshot" | "--screenshot-at" | "--shot-every" => {
                let v = value(args, i, a)?.to_string();
                i += 1;
                match a {
                    // 0 = no frame limit (like a window without --frames)
                    "--frames" => o.frames = Some(v.parse::<u64>().map_err(|_| "frames: number expected")?),
                    "--max-fps" => max_fps = Some(v.parse().map_err(|_| "max-fps: number expected")?),
                    "--size" | "--screen" => {
                        let (w, h) = v.split_once('x').ok_or("size: use WIDTHxHEIGHT")?;
                        o.size = (w.parse().map_err(|_| "size: bad width")?, h.parse().map_err(|_| "size: bad height")?);
                    }
                    "--assets" => assets = PathBuf::from(v),
                    "--data" => data = PathBuf::from(v),
                    "--screenshot" | "--screenshot-at" => o.screenshot = Some(PathBuf::from(v)),
                    "--shot-every" => o.shot_every = v.parse().map_err(|_| "shot-every: number expected")?,
                    _ => unreachable!(),
                }
            }
            other => return Err(format!("unknown option {}", other)),
        }
        i += 1;
    }
    o.assets = Some(assets);
    o.data = Some(data);
    // a window renders without a cap (0); --headless has no frames to spare,
    // it simulates the iworld.cfg rate
    o.max_fps = max_fps.unwrap_or(if o.headless { HEADLESS_FPS } else { 0 });
    Ok(o)
}

fn usage() -> &'static str {
    "miniworld — MiniWorld 0.30.0 game engine (Rust port of AppPlay/Ogre)

USAGE:
    miniworld                              desktop window (needs a display)
    miniworld [--assets DIR] [--data DIR] [--size WxH] [--max-fps N] [--quiet]
    miniworld [--headless] [--frames N] [--click X,Y]... [--screenshot FILE]
    miniworld [--headless] [--lua CODE]... [--shot-every N]

OPTIONS:
    --headless            run without a window (script boot, ticks, rendering)
    --frames N            stop after N frames (headless default: 30, a window: until closed; 0 = no limit)
    --screenshot FILE     write the last rendered frame as PNG
    --shot-every N        save every N-th frame under <data>/frames
    --assets DIR          asset root (default: ./assets, or $MINIWORLD_ASSETS)
    --data DIR            writable data dir (default: ./data, or $MINIWORLD_DATA)
    --size WxH            render size (default 1280x720, the iworld.cfg window)
    --max-fps N           frame rate cap of the window, 0 = no cap (default 0);
                          --headless simulates 30 frames per second (the iworld.cfg setting)
                          whatever the cap; the simulation always steps 30 times a second
    --click [F:]X,Y        click at window pixels X,Y at frame F (default 20; repeatable)
    --lua CODE            run Lua CODE after the boot (repeatable); results are printed
    --lua-after CODE      run Lua CODE after the last frame (repeatable)
    --lua-at F:CODE       run Lua CODE when frame F begins (repeatable)
    --keys KEY:FROM-TO    hold KEY over that frame range (repeatable; w a s d space up down left right shift)
    in a world: WASD walk, Space jump, the mouse turns the camera while it is locked (~ toggles the lock)
    --render MODE        auto (default): the GPU rasterises the frames when a graphics adapter
                          works, else the software renderer; gpu: the GPU even on a software
                          adapter (lavapipe / WARP); cpu: the software renderer
    --vsync               present at the display's refresh rate (default: as fast as frames come)
    --no-vsync            present every frame without waiting for the display
    --quiet               only warnings and errors on the console
    --quit-on-esc         Escape closes the window
    -h, --help            show this help"
}

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let opts = match parse(&args) {
        Ok(o) => o,
        Err(e) => {
            if !e.is_empty() {
                eprintln!("error: {}", e);
            }
            println!("{}", usage());
            std::process::exit(if e.is_empty() { 0 } else { 2 });
        }
    };
    let assets = opts.assets.clone().unwrap_or_default();
    let data = opts.data.clone().unwrap_or_default();
    // `--frames N` stops after N simulation steps, 0 = no limit; without it
    // headless runs 30 steps and a window runs until closed
    let requested = opts.frames.unwrap_or(if opts.headless { 30 } else { 0 });
    let stop_frame = (requested > 0).then_some(requested);
    let auto = Automation::new(stop_frame, &data).with_clicks(opts.clicks.clone()).with_shots(opts.screenshot.clone(), opts.shot_every).with_lua(opts.lua.clone(), opts.lua_after.clone()).with_keys(opts.keys.clone()).with_lua_at(opts.lua_at.clone());
    let started = Instant::now();
    if opts.headless || !display_available() {
        run_headless(opts, &assets, &data, auto, started);
    } else {
        run_desktop(opts, &assets, &data, auto, started);
    }
}

/// End-of-run report (headless runs and `--frames` window runs).
pub fn report(app: &App, info: &RunInfo, started: Instant) {
    println!("{}", app.summary());
    if app.renders != app.frames {
        // the window loop renders faster than the simulation steps
        let loop_secs = (started.elapsed().as_millis() as u64).saturating_sub(info.boot_ms as u64) as f64 / 1000.0;
        let fps = if loop_secs > 0.0 { app.renders as f64 / loop_secs } else { 0.0 };
        println!("frames rendered: {} ({:.0} fps over the frame loop; simulation steps: {})", app.renders, fps, app.frames);
    }
    println!("boot: {} toc entries, {} ui files, {} boot errors, {} ms", info.toc, info.ui_files, info.errors.len(), info.boot_ms);
    println!("lua: {}", app.vm.borrow().stats_line());
    let recent_n = std::env::var("MW_RECENT").ok().and_then(|v| v.parse::<usize>().ok()).filter(|n| *n > 0).unwrap_or(25);
    let recent = app.vm.borrow().recent_errors(recent_n);
    println!("recent lua errors ({}):", recent.len());
    for e in recent.iter().rev() {
        println!("  {}", e);
    }
    // every distinct message of the run, most frequent first — the recent
    // list only shows the tail of the log
    let histogram = app.vm.borrow().error_histogram(30);
    if histogram.len() > 1 || histogram.first().is_some_and(|(c, _)| *c > 1) {
        println!("lua errors by message:");
        for (count, message) in &histogram {
            println!("  {:>6} {}", count, message);
        }
    }
    println!("boot errors ({}):", info.errors.len());
    for e in info.errors.iter().take(15) {
        println!("  {}", e);
    }
    if let Some(path) = &info.screenshot {
        println!("screenshot: {}", path.display());
    }
    if !info.saved.is_empty() {
        println!("frames saved: {} ({})", info.saved.len(), info.saved[0].parent().map(|p| p.display().to_string()).unwrap_or_default());
    }
    let missing = app.engine.borrow().ui.stats.missing_textures.clone();
    if !missing.is_empty() {
        println!("missing textures ({}):", missing.len());
        for m in missing.iter().take(40) {
            println!("  {}", m);
        }
    }
    let (stubs, members, mut counts) = {
        let e = app.engine.borrow();
        let counts: Vec<(u32, String, String)> = e.stub_counts.iter().map(|((m, n), c)| (*c, m.clone(), n.clone())).collect();
        (e.stats.stub_calls, e.stats.stub_members, counts)
    };
    counts.sort_by(|a, b| b.0.cmp(&a.0).then(a.1.cmp(&b.1)));
    println!("stubs: {} calls over {} native members without an implementation", stubs, members);
    for (c, m, n) in counts.iter().take(40) {
        println!("  {:>6} {}.{}", c, m, n);
    }
    if std::env::var_os("MW_PROFILE").is_some() {
        let mut handlers: Vec<(u128, u64, String, String)> = {
            let map = miniworld_engine::game::ui::HANDLER_PROFILE.lock().unwrap();
            let e = app.engine.borrow();
            map.iter()
                .map(|((frame, handler), (count, ns))| {
                    let name = e.ui.frame(*frame).map(|f| f.name.clone()).unwrap_or_default();
                    (*ns, *count, name, handler.clone())
                })
                .collect()
        };
        handlers.sort_by(|a, b| b.0.cmp(&a.0));
        println!("ui handlers by time ({} ms total):", handlers.iter().map(|h| h.0).sum::<u128>() / 1_000_000);
        for (ns, count, frame, handler) in handlers.iter().take(20) {
            println!("  {:>8} ms {:>7} calls {}.{}", ns / 1_000_000, count, frame, handler);
        }
        let mut calls: Vec<(u64, String, String)> = {
            let e = app.engine.borrow();
            e.impl_counts.iter().map(|((m, n), c)| (*c, m.clone(), n.clone())).collect()
        };
        calls.sort_by(|a, b| b.0.cmp(&a.0));
        println!("native calls by member ({} total):", calls.iter().map(|c| c.0).sum::<u64>());
        for (count, module, member) in calls.iter().take(25) {
            println!("  {:>8} {}.{}", count, module, member);
        }
    }
    println!("total {} ms", started.elapsed().as_millis());
}

/// Visible UI tree on stdout, for layout debugging (`MW_DUMP_UI`).
fn dump_ui(app: &App) {
    let e = app.engine.borrow();
    let mut lines: Vec<String> = Vec::new();
    for id in e.ui.draw_order.iter() {
        let Some(f) = e.ui.frame(*id) else { continue };
        if !e.ui.is_shown_chain(*id) {
            continue;
        }
        lines.push(format!("frame {:>3} {:<28} {:<12} rect {:?} anchors {:?}", f.id, f.name, f.kind, f.rect, f.anchors));
        for r in &f.regions {
            let Some(reg) = e.ui.region(*r) else { continue };
            if !reg.shown {
                continue;
            }
            let desc = match &reg.kind {
                miniworld_engine::game::ui::RegionKind::Texture(t) => {
                    let anim = match (t.anim, e.ui.uv_anim_state(reg.id)) {
                        (Some((rows, cols)), Some(an)) => format!(" anim {rows}x{cols} running interval {} loop {}", an.interval_ms, an.is_loop),
                        (Some((rows, cols)), None) => format!(" anim {rows}x{cols} stopped"),
                        (None, _) => String::new(),
                    };
                    let uv = if t.uv_type.is_none() { String::new() } else { format!(" uvtype {:?}", t.uv_type) };
                    format!("Texture {} {} sub {:?} color {:?} alpha {}{}{}", t.file, t.uvname, t.sub, t.color.to_rgba8(), t.alpha, anim, uv)
                }
                miniworld_engine::game::ui::RegionKind::FontString(fs) => {
                    let resolved = e.ui.resolve_text(&fs.text, &e.defs).into_owned();
                    let chars = resolved.chars().count();
                    format!("Text len {} {:?} font {} px {:?} scale {} alpha {} color {:?}", chars, resolved.chars().take(30).collect::<String>(), fs.font, e.ui.fonts.get(&fs.font).map(|d| d.px), fs.scale, fs.alpha, fs.color.to_rgba8())
                }
            };
            lines.push(format!("    region {:>3} {:<24} rect {:<28?} {}", reg.id, reg.name, reg.rect, desc));
        }
    }
    for l in lines.iter().take(8000) {
        println!("{}", l);
    }
}

fn run_headless(opts: Options, assets: &std::path::Path, data: &std::path::Path, mut auto: Automation, started: Instant) {
    let mut host = match HeadlessHost::new(assets, data, opts.quiet) {
        Ok(h) => h,
        Err(e) => {
            eprintln!("error: {}", e);
            std::process::exit(1);
        }
    };
    host.app.quit_on_esc = false;
    host.app.engine.borrow_mut().reset_render(opts.size.0, opts.size.1);
    // without a window the frames run as fast as they render: `--max-fps` is
    // the rate that is simulated (the time step of a frame), 0 = the default
    let sim_fps = if opts.max_fps > 0 { opts.max_fps } else { HEADLESS_FPS };
    host.app.engine.borrow_mut().root.config.max_fps = sim_fps;
    let t0 = Instant::now();
    let boot = host.app.boot();
    let mut info = RunInfo { boot_ms: t0.elapsed().as_millis(), ..Default::default() };
    match &boot {
        Ok(n) => {
            info.toc = *n;
            info.errors = host.app.boot_errors.clone();
            info.ui_files = host.app.ui_files.len();
        }
        Err(e) => info.errors = vec![e.clone()],
    }
    if boot.is_ok() {
        // no limit (`--frames 0`): until the scripts quit the engine
        let n = auto.stop_frame.unwrap_or(u64::MAX);
        let mut out = std::io::stdout();
        auto.after_boot(&mut host.app, &mut out);
        for _ in 0..n.saturating_add(2) {
            auto.before_frame(&mut host.app);
            host.app.on_frame(1.0 / sim_fps as f64);
            auto.after_frame(&mut host.app);
            if host.app.quit {
                break;
            }
        }
        if std::env::var_os("MW_DUMP_UI").is_some() {
            dump_ui(&host.app);
        }
        if !auto.lua_after.is_empty() {
            auto.after_frames(&mut host.app, &mut std::io::stdout());
        }
        let (_, written) = auto.finish(&mut host.app);
        host.app.shutdown();
        info.screenshot = written;
        info.saved = auto.saved().to_vec();
    }
    report(&host.app, &info, started);
    if boot.is_err() {
        std::process::exit(1);
    }
}

fn run_desktop(opts: Options, assets: &std::path::Path, data: &std::path::Path, auto: Automation, started: Instant) {
    // the window shows the startup screen while the engine boots on its own
    // thread; a failed startup is shown there, and the window stays up until
    // the user closes it (scripted runs leave at once)
    let run = desktop::DesktopRun { assets: assets.to_path_buf(), data: data.to_path_buf(), width: opts.size.0, height: opts.size.1, max_fps: opts.max_fps, quiet: opts.quiet, quit_on_esc: opts.quit_on_esc, auto, render: opts.render, vsync: opts.vsync, gpu: false };
    // the report is printed for scripted runs only (the host decides); an
    // interactive session ends silently as before
    match desktop::run(run, move |app, info| report(app, info, started)) {
        Ok(info) => {
            if let Some(e) = info.errors.first() {
                eprintln!("error: {}", e);
                std::process::exit(1);
            }
        }
        Err(e) => {
            eprintln!("error: {}", e);
            if cfg!(target_os = "linux") {
                eprintln!("no display? use --headless");
            } else {
                eprintln!("could not open a desktop window; use --headless for the windowless mode");
            }
            std::process::exit(1);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn v(s: &[&str]) -> Vec<String> {
        s.iter().map(|x| x.to_string()).collect()
    }

    #[test]
    fn parse_options() {
        let o = parse(&v(&["--headless", "--frames", "7", "--size", "640x360", "--screenshot", "a.png", "--shot-every", "2"])).unwrap();
        assert!(o.headless && o.frames == Some(7) && o.size == (640, 360) && o.max_fps == 30 && o.shot_every == 2);
        assert!(o.screenshot.is_some() && o.assets.is_some() && o.data.is_some() && !o.quit_on_esc);
        assert!(parse(&v(&["--help"])).unwrap_err().is_empty());
        assert!(parse(&v(&["--frames"])).is_err());
        assert!(parse(&v(&["--frames", "x"])).is_err());
        assert!(parse(&v(&["--size", "640"])).is_err());
        assert!(parse(&v(&["--size", "ax360"])).is_err());
        assert!(parse(&v(&["--bogus"])).is_err());
        assert_eq!(parse(&v(&[])).unwrap().frames, None, "no limit unless given");
        assert_eq!(parse(&v(&["--frames", "0"])).unwrap().frames, Some(0), "0 frames = no limit, in both modes");
        assert!(!usage().is_empty());
    }

    #[test]
    fn max_fps_defaults() {
        // a window renders uncapped; --headless simulates the iworld.cfg rate
        assert_eq!(parse(&v(&[])).unwrap().max_fps, 0);
        assert_eq!(parse(&v(&["--frames", "10"])).unwrap().max_fps, 0);
        assert_eq!(parse(&v(&["--headless"])).unwrap().max_fps, HEADLESS_FPS);
        // an explicit cap wins in both modes
        assert_eq!(parse(&v(&["--max-fps", "60"])).unwrap().max_fps, 60);
        assert_eq!(parse(&v(&["--headless", "--max-fps", "20"])).unwrap().max_fps, 20);
        assert_eq!(parse(&v(&["--max-fps", "0"])).unwrap().max_fps, 0);
        // 0 stays 0 here; run_headless simulates the default rate for it
        assert_eq!(parse(&v(&["--headless", "--max-fps", "0"])).unwrap().max_fps, 0);
        assert!(parse(&v(&["--max-fps"])).is_err());
        assert!(parse(&v(&["--max-fps", "x"])).is_err());
    }
}
