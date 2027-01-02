//! XML document model (`Ogre::XMLData` / `Ogre::XMLNode`, originally TiXml).
//!
//! The engine reads UI layouts (`<Ui><Frame …>`), engine configs
//! (`iworld.cfg`), block geometry (`blockgeom.xml`) and terrain layers
//! (`terrgen.xml`) with this. Parsing is lenient: unknown constructs are
//! skipped, attributes and text are unescaped.

use std::fmt;

use quick_xml::events::Event;
use quick_xml::Reader;

#[derive(Clone, Debug, Default, PartialEq)]
pub struct XmlNode {
    pub name: String,
    pub attrs: Vec<(String, String)>,
    pub children: Vec<XmlNode>,
    pub text: String,
}

#[derive(Debug)]
pub enum XmlError {
    Parse(String),
}

impl fmt::Display for XmlError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            XmlError::Parse(m) => write!(f, "xml parse error: {}", m),
        }
    }
}

impl std::error::Error for XmlError {}

/// Drop the TOC-style `##comment` lines some shipped UI documents carry
/// (`AccountBind.xml`: `##账号绑定&解绑`); the original reader skips them
/// like in a `.toc` file.
pub fn strip_hash_comment_lines(text: &str) -> String {
    let mut out = String::with_capacity(text.len());
    for line in text.split_inclusive('\n') {
        if line.trim_start().starts_with('#') {
            continue;
        }
        out.push_str(line);
    }
    out
}

impl XmlNode {
    pub fn new(name: &str) -> XmlNode {
        XmlNode { name: name.to_string(), attrs: Vec::new(), children: Vec::new(), text: String::new() }
    }

    /// Parse an XML document and return its root element.
    pub fn parse(data: &[u8]) -> Result<XmlNode, XmlError> {
        let text = crate::util::text::decode_lossy(data);
        let mut reader = Reader::from_str(&text);
        reader.config_mut().trim_text(true);
        let mut stack: Vec<XmlNode> = Vec::new();
        let mut root: Option<XmlNode> = None;
        loop {
            match reader.read_event() {
                Ok(Event::Start(e)) => {
                    let node = XmlNode { name: element_name(e.name().as_ref()), attrs: element_attrs(e.attributes()), children: Vec::new(), text: String::new() };
                    stack.push(node);
                }
                Ok(Event::Empty(e)) => {
                    let node = XmlNode { name: element_name(e.name().as_ref()), attrs: element_attrs(e.attributes()), children: Vec::new(), text: String::new() };
                    attach(&mut stack, &mut root, node);
                }
                Ok(Event::End(_)) => {
                    if let Some(done) = stack.pop() {
                        attach(&mut stack, &mut root, done);
                    }
                }
                Ok(Event::Text(t)) => {
                    if let Some(top) = stack.last_mut() {
                        let txt = t.decode().unwrap_or_default();
                        top.text.push_str(&txt);
                    }
                }
                Ok(Event::CData(t)) => {
                    if let Some(top) = stack.last_mut() {
                        top.text.push_str(&String::from_utf8_lossy(&t.into_inner()));
                    }
                }
                Ok(Event::Eof) => break,
                Ok(_) => {}
                Err(err) => return Err(XmlError::Parse(err.to_string())),
            }
        }
        root.ok_or_else(|| XmlError::Parse("no root element".into()))
    }

    pub fn parse_str(text: &str) -> Result<XmlNode, XmlError> {
        XmlNode::parse(text.as_bytes())
    }



    pub fn attr(&self, name: &str) -> Option<&str> {
        self.attrs.iter().find(|(k, _)| k == name).map(|(_, v)| v.as_str())
    }
    pub fn has_attr(&self, name: &str) -> bool {
        self.attr(name).is_some()
    }
    pub fn attr_or<'s>(&'s self, name: &str, default: &'s str) -> &'s str {
        self.attr(name).unwrap_or(default)
    }
    pub fn attr_int(&self, name: &str, default: i32) -> i32 {
        self.attr(name).map(|v| crate::ogre::csv::parse_int(v)).unwrap_or(default)
    }
    pub fn attr_i64(&self, name: &str, default: i64) -> i64 {
        self.attr(name).map(|v| v.trim().parse().unwrap_or(default)).unwrap_or(default)
    }
    pub fn attr_f32(&self, name: &str, default: f32) -> f32 {
        self.attr(name).map(|v| crate::ogre::csv::parse_f64(v) as f32).unwrap_or(default)
    }
    pub fn attr_f64(&self, name: &str, default: f64) -> f64 {
        self.attr(name).map(crate::ogre::csv::parse_f64).unwrap_or(default)
    }
    /// `hidden="true"`, `hidden="1"`, `hidden="false"`.
    pub fn attr_bool(&self, name: &str, default: bool) -> bool {
        match self.attr(name) {
            Some(v) => matches!(v.trim(), "true" | "1" | "yes" | "on"),
            None => default,
        }
    }
    /// Colour attribute as 0-255 components (`<Color r g b a>`).
    pub fn color(&self) -> Option<crate::ogre::math::Color> {
        let c = self.first_child("Color")?;
        Some(crate::ogre::math::Color::from_rgba8(
            c.attr_int("r", 255) as u8,
            c.attr_int("g", 255) as u8,
            c.attr_int("b", 255) as u8,
            c.attr_int("a", 255) as u8,
        ))
    }

    pub fn text_trim(&self) -> &str {
        self.text.trim()
    }

    pub fn children_named(&self, name: &str) -> Vec<&XmlNode> {
        // the shipped UI files mix tag cases (`<size>` vs `<Size>`,
        // `<texture>` vs `<Texture>`); the original TiXml-based engine
        // accepted both
        self.children.iter().filter(|c| c.name.eq_ignore_ascii_case(name)).collect()
    }
    pub fn first_child(&self, name: &str) -> Option<&XmlNode> {
        self.children.iter().find(|c| c.name.eq_ignore_ascii_case(name))
    }
    pub fn child_text(&self, name: &str) -> Option<&str> {
        self.first_child(name).map(|c| c.text_trim())
    }
    pub fn child_int(&self, name: &str, default: i32) -> i32 {
        self.child_text(name).map(crate::ogre::csv::parse_int).unwrap_or(default)
    }
    pub fn child_f32(&self, name: &str, default: f32) -> f32 {
        self.child_text(name).map(crate::ogre::csv::parse_f64).map(|v| v as f32).unwrap_or(default)
    }
    /// Child element carrying an `x`/`y` attribute pair (`<AbsDimension x= y=>`).
    pub fn child_xy(&self, name: &str) -> Option<(f32, f32)> {
        let c = self.first_child(name)?;
        Some((c.attr_f32("x", 0.0), c.attr_f32("y", 0.0)))
    }
    pub fn set_attr(&mut self, name: &str, value: &str) {
        if let Some(pair) = self.attrs.iter_mut().find(|(k, _)| k == name) {
            pair.1 = value.to_string();
        } else {
            self.attrs.push((name.to_string(), value.to_string()));
        }
    }
    pub fn set_text(&mut self, text: &str) {
        self.text = text.to_string();
    }

    /// Simple serialisation (indented).
    pub fn to_xml(&self) -> String {
        let mut out = String::new();
        self.write(&mut out, 0);
        out
    }

    fn write(&self, out: &mut String, depth: usize) {
        for _ in 0..depth {
            out.push('\t');
        }
        out.push('<');
        out.push_str(&self.name);
        for (k, v) in &self.attrs {
            out.push(' ');
            out.push_str(k);
            out.push_str("=\"");
            out.push_str(&crate::util::text::xml_escape(v));
            out.push('"');
        }
        if self.children.is_empty() && self.text.trim().is_empty() {
            out.push_str("/>\n");
            return;
        }
        out.push('>');
        let text = self.text.trim();
        if !text.is_empty() && self.children.is_empty() {
            out.push_str(&crate::util::text::xml_escape(text));
        }
        out.push('\n');
        for c in &self.children {
            c.write(out, depth + 1);
        }
        for _ in 0..depth {
            out.push('\t');
        }
        out.push_str("</");
        out.push_str(&self.name);
        out.push_str(">\n");
    }
}

fn element_name(raw: &[u8]) -> String {
    String::from_utf8_lossy(raw).trim().to_string()
}

fn element_attrs(attrs: quick_xml::events::attributes::Attributes) -> Vec<(String, String)> {
    attrs
        .flatten()
        .map(|a| {
            let key = element_name(a.key.as_ref());
            let val = a.normalized_value(quick_xml::XmlVersion::Implicit1_0).map(|c| c.into_owned()).unwrap_or_else(|_| String::from_utf8_lossy(&a.value).into_owned());
            (key, val)
        })
        .collect()
}

fn attach(stack: &mut Vec<XmlNode>, root: &mut Option<XmlNode>, node: XmlNode) {
    if let Some(top) = stack.last_mut() {
        top.children.push(node);
    } else if root.is_none() {
        *root = Some(node);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_ui_style_xml() {
        let xml = r#"<?xml version="1.0" encoding="utf-8"?>
<Ui>
  <Frame name="F" parent="UIClient" hidden="true">
    <Size><AbsDimension x="10" y="20"/></Size>
    <Anchors><Anchor point="topleft" relativeTo="$parent"><Offset><AbsDimension x="5" y="-3"/></Offset></Anchor></Anchors>
    <Scripts><OnLoad>Hello();</OnLoad></Scripts>
  </Frame>
  <FontString name="S" text="a &amp; b 迷你"/>
  <Empty/>
</Ui>"#;
        let root = XmlNode::parse_str(xml).unwrap();
        assert_eq!(root.name, "Ui");
        let f = root.first_child("Frame").unwrap();
        assert_eq!(f.attr("name"), Some("F"));
        assert!(f.attr_bool("hidden", false));
        let size = f.first_child("Size").unwrap();
        assert_eq!(size.child_xy("AbsDimension"), Some((10.0, 20.0)));
        let off = f
            .first_child("Anchors")
            .unwrap()
            .first_child("Anchor")
            .unwrap()
            .first_child("Offset")
            .unwrap()
            .child_xy("AbsDimension")
            .unwrap();
        assert_eq!(off, (5.0, -3.0));
        assert_eq!(f.child_text("Scripts/OnLoad").or(f.first_child("Scripts").unwrap().child_text("OnLoad")), Some("Hello();"));
        assert_eq!(root.first_child("FontString").unwrap().attr("text"), Some("a & b 迷你"));
        assert_eq!(root.first_child("Empty").unwrap().children.len(), 0);
        let round = XmlNode::parse_str(&root.to_xml()).unwrap();
        assert_eq!(round.first_child("FontString").unwrap().attr("text"), Some("a & b 迷你"));
    }

    #[test]
    fn missing_attrs_use_defaults() {
        let n = XmlNode::parse_str("<a x='7' f='2.5' b='false'/>".replace('\'', "\"").as_str()).unwrap();
        assert_eq!(n.attr_int("x", 0), 7);
        assert_eq!(n.attr_int("nope", 3), 3);
        assert_eq!(n.attr_f32("f", 0.0), 2.5);
        assert!(!n.attr_bool("b", true));
        assert!(n.attr_bool("c", true));
    }
}
