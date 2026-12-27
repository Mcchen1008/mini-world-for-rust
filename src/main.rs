//! `miniworld` — the engine executable.
//!
//! ```
//! miniworld                       # desktop window (needs a display)
//! miniworld --headless            # boot the full script stack and run 30 frames
//! miniworld --headless --frames 120 --screenshot out.png
//! miniworld --assets ../assets --data ./data --size 960x540 --max-fps 30
//! ```

use std::path::PathBuf;
use std::time::Instant;

use miniworld_engine::platform::{default_dirs, desktop, display_available, headless::HeadlessHost};
use miniworld_engine::ogre::app::App;

/// Command line options (mirrors the Android intent extras the Java host read).
#[derive(Debug)]
struct Options {
    headless: bool,
    frames: u64,
    max_fps: i32,
    size: (u32, u32),
    assets: Option<PathBuf>,
    data: Option<PathBuf>,
    screenshot: Option<PathBuf>,
    shot_every: u64,
    quiet: bool,
    quit_on_esc: bool,
    /// Window pixel positions to click at frame 20 (headless testing).
    clicks: Vec<(f32, f32)>,
    /// Lua snippets to run after the boot (`--lua CODE`, repeatable).
    lua: Vec<String>,
}

/// Value following option `i` in `args`.
fn value<'a>(args: &'a [String], i: usize, name: &str) -> Result<&'a str, String> {
    args.get(i + 1).map(String::as_str).ok_or_else(|| format!("{} needs a value", name))
}

fn parse(args: &[String]) -> Result<Options, String> {
    let (mut assets, mut data) = default_dirs();
    let mut o = Options { headless: false, frames: 30, max_fps: 30, size: (1280, 720), assets: None, data: None, screenshot: None, shot_every: 0, quiet: false, quit_on_esc: false, clicks: Vec::new(), lua: Vec::new() };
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
            "--click" => {
                let v = value(args, i, a)?.to_string();
                i += 1;
                let (x, y) = v.split_once(',').ok_or("click: use X,Y")?;
                o.clicks.push((x.parse().map_err(|_| "click: bad x")?, y.parse().map_err(|_| "click: bad y")?));
            }
            "--quit-on-esc" => o.quit_on_esc = true,
            "--help" | "-h" => return Err(String::new()),
            "--frames" | "--max-fps" | "--size" | "--screen" | "--assets" | "--data" | "--screenshot" | "--screenshot-at" | "--shot-every" => {
                let v = value(args, i, a)?.to_string();
                i += 1;
                match a {
                    "--frames" => o.frames = v.parse().map_err(|_| "frames: number expected")?,
                    "--max-fps" => o.max_fps = v.parse().map_err(|_| "max-fps: number expected")?,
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
    Ok(o)
}

fn usage() -> &'static str {
    "miniworld — MiniWorld 0.30.0 game engine (Rust port of AppPlay/Ogre)

USAGE:
    miniworld                              desktop window
    miniworld --headless [--frames N] [--screenshot FILE] [--shot-every N]
    miniworld [--assets DIR] [--data DIR] [--size WxH] [--max-fps N] [--quiet]
    miniworld --headless [--frames N] [--click X,Y]... [--screenshot FILE] [--shot-every N]

OPTIONS:
    --headless            run without a window (script boot, ticks, rendering)
    --frames N            stop after N frames in headless mode (default 30)
    --screenshot FILE     write the last rendered frame as PNG
    --shot-every N        save every N-th frame under <data>/frames
    --assets DIR          asset root (default: ./assets, or $MINIWORLD_ASSETS)
    --data DIR            writable data dir (default: ./data, or $MINIWORLD_DATA)
    --size WxH            render size (default 1280x720, the iworld.cfg window)
    --max-fps N           frame cap (default 30, the iworld.cfg setting)
    --click X,Y           (headless) click at window pixels X,Y at frame 20
    --lua CODE            run Lua CODE after the boot (repeatable); results are printed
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
    let headless = opts.headless || !display_available();
    let started = Instant::now();
    if headless {
        run_headless(opts, &assets, &data, started);
    } else {
        run_desktop(opts, &assets, &data);
    }
}

fn run_headless(mut opts: Options, assets: &std::path::Path, data: &std::path::Path, started: Instant) {
    let mut host = match HeadlessHost::new(assets, data, opts.quiet) {
        Ok(h) => h,
        Err(e) => {
            eprintln!("error: {}", e);
            std::process::exit(1);
        }
    };
    host.app.quit_on_esc = false;
    host.app.engine.borrow_mut().reset_render(opts.size.0, opts.size.1);
    host.app.engine.borrow_mut().root.config.max_fps = opts.max_fps;
    let n = opts.frames;
    let clicks = std::mem::take(&mut opts.clicks);
    let shot_every = if opts.shot_every > 0 { opts.shot_every } else { 0 };
    let t0 = Instant::now();
    let boot = host.app.boot();
    let boot_ms = t0.elapsed().as_millis();
    let (toc, errors, ui_files) = {
        let app = &host.app;
        match &boot {
            Ok(n) => (*n, app.boot_errors.clone(), app.ui_files.clone()),
            Err(e) => (0, vec![e.clone()], Vec::new()),
        }
    };
    let mut png = None;
    if boot.is_ok() {
        for code in &opts.lua {
            match host.app.eval_lua(code) {
                Ok(values) => {
                    if !values.is_empty() {
                        println!("lua> {}", values.join("\t"));
                    }
                }
                Err(e) => println!("lua error: {}", e),
            }
        }
        for _ in 0..n {
            if host.app.frames == 20 {
                for &(x, y) in &clicks {
                    host.app.click(x, y);
                }
            }
            host.app.on_frame(1.0 / opts.max_fps.max(1) as f64);
            if host.app.quit {
                break;
            }
            if shot_every > 0 && host.app.frames % shot_every == 0 {
                let shot = host.app.png();
                if let Some(p) = host.save_frame(&data.join("frames"), host.app.frames, shot.as_deref()) {
                    host.frames.push(p);
                }
            }
        }
        png = host.app.png();
    }
    host.app.shutdown();
    // visible UI tree, for layout debugging
    if std::env::var_os("MW_DUMP_UI").is_some() {
        let e = host.app.engine.borrow();
        let mut lines: Vec<String> = Vec::new();
        for id in e.ui.draw_order.iter() {
            let Some(f) = e.ui.frame(*id) else { continue };
            if !e.ui.is_shown_chain(*id) {
                continue;
            }
            lines.push(format!("frame {:>3} {:<28} {:<12} rect {:?}", f.id, f.name, f.kind, f.rect));
            for r in &f.regions {
                let Some(reg) = e.ui.region(*r) else { continue };
                if !reg.shown {
                    continue;
                }
                let desc = match &reg.kind {
                    miniworld_engine::game::ui::RegionKind::Texture(t) => format!("Texture {} {}", t.file, t.uvname),
                    miniworld_engine::game::ui::RegionKind::FontString(fs) => {
                        let resolved = e.ui.resolve_text(&fs.text, &e.defs).into_owned();
                        let chars = resolved.chars().count();
                        format!("Text len {} {:?} font {} px {:?} scale {} alpha {} color {:?}", chars, resolved.chars().take(30).collect::<String>(), fs.font, e.ui.fonts.get(&fs.font).map(|d| d.px), fs.scale, fs.alpha, fs.color.to_rgba8())
                    }
                };
                lines.push(format!("    region {:>3} {:<24} rect {:<28?} {}", reg.id, reg.name, reg.rect, desc));
            }
        }
        for l in lines.iter().take(400) {
            println!("{}", l);
        }
    }
    let summary = host.app.summary();
    println!("{}", summary);
    println!("boot: {} toc entries, {} ui files, {} boot errors, {} ms", toc, ui_files.len(), errors.len(), boot_ms);
    println!("lua: {}", host.app.vm.borrow().stats_line());
    let recent = host.app.vm.borrow().recent_errors(25);
    println!("recent lua errors ({}):", recent.len());
    for e in recent.iter().rev() {
        println!("  {}", e);
    }
    println!("boot errors ({}):", errors.len());
    for e in errors.iter().take(15) {
        println!("  {}", e);
    }
    if let Some(path) = &opts.screenshot {
        if let Some(bytes) = png.as_ref() {
            match std::fs::create_dir_all(path.parent().unwrap_or(std::path::Path::new("."))).and_then(|_| std::fs::write(path, bytes)) {
                Ok(()) => println!("screenshot: {}", path.display()),
                Err(e) => eprintln!("screenshot failed: {}", e),
            }
        }
    }
    if !host.frames.is_empty() {
        println!("frames saved: {}", host.frames.len());
    }
    let (stubs, members, mut counts) = {
        let e = host.app.engine.borrow();
        let counts: Vec<(u32, String, String)> = e.stub_counts.iter().map(|((m, n), c)| (*c, m.clone(), n.clone())).collect();
        (e.stats.stub_calls, e.stats.stub_members, counts)
    };
    counts.sort_by(|a, b| b.0.cmp(&a.0).then(a.1.cmp(&b.1)));
    println!("stubs: {} calls over {} native members without an implementation", stubs, members);
    for (c, m, n) in counts.iter().take(40) {
        println!("  {:>6} {}.{}", c, m, n);
    }
    println!("total {} ms", started.elapsed().as_millis());
    if boot.is_err() {
        std::process::exit(1);
    }
}

fn run_desktop(opts: Options, assets: &std::path::Path, data: &std::path::Path) {
    let app = match App::new(assets, data, false, opts.quiet) {
        Ok(a) => a,
        Err(e) => {
            eprintln!("error: {}", e);
            std::process::exit(1);
        }
    };
    if let Err(e) = desktop::run(app, opts.size.0, opts.size.1, opts.max_fps, opts.quit_on_esc) {
        eprintln!("error: {}", e);
        eprintln!("no display? use --headless");
        std::process::exit(1);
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
        assert!(o.headless && o.frames == 7 && o.size == (640, 360) && o.max_fps == 30 && o.shot_every == 2);
        assert!(o.screenshot.is_some() && o.assets.is_some() && o.data.is_some() && !o.quit_on_esc);
        assert!(parse(&v(&["--help"])).unwrap_err().is_empty());
        assert!(parse(&v(&["--frames"])).is_err());
        assert!(parse(&v(&["--frames", "x"])).is_err());
        assert!(parse(&v(&["--size", "640"])).is_err());
        assert!(parse(&v(&["--size", "ax360"])).is_err());
        assert!(parse(&v(&["--bogus"])).is_err());
        assert_eq!(parse(&v(&[])).unwrap().frames, 30);
        assert!(!usage().is_empty());
    }
}
