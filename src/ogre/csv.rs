//! `Ogre::CSVParser` — reads the game's `csvdef` tables.
//!
//! Every table has two header rows: a descriptive one (usually Chinese) and
//! the field-name row (`ID`, `Name`, `ENName`, …). Data follows from row 3.
//! Fields are returned as strings; typed accessors convert on demand.
//!
//! ```text
//! 物品ID,中文名称,…        ← description row
//! ID,Name,ENName,…          ← field-name row
//! 0,空气,Air,…              ← data
//! ```

use crate::util::text::{decode_text, strip_bom};

#[derive(Clone, Debug)]
pub struct CsvTable {
    /// Field names from the header row (row index 2 by default).
    pub columns: Vec<String>,
    /// Description row.
    pub comments: Vec<String>,
    pub rows: Vec<Vec<String>>,
    /// Id column name, "ID" unless a table names it differently.
    pub id_column: String,
}

impl Default for CsvTable {
    fn default() -> CsvTable {
        CsvTable { columns: Vec::new(), comments: Vec::new(), rows: Vec::new(), id_column: "ID".to_string() }
    }
}

impl CsvTable {
    /// Parse CSV text. `header_rows` counts rows before the data (2 for the
    /// game's csvdef tables; 1 or 0 for plain CSV).
    pub fn parse(text: &str, header_rows: usize) -> CsvTable {
        let records = parse_records(text);
        let mut t = CsvTable::default();
        if records.is_empty() {
            return t;
        }
        let names_row = if header_rows >= 2 { 1 } else { 0 };
        if records.len() > names_row {
            t.columns = records[names_row]
                .iter()
                .map(|c| normalize_header(c))
                .collect();
        }
        if header_rows >= 2 {
            if let Some(first) = records.first() {
                t.comments = first.iter().map(|s| s.trim().to_string()).collect();
            }
        }
        t.rows = records.into_iter().skip(header_rows).filter(|r| !row_is_blank(r)).collect();
        t
    }

    pub fn parse_bytes(bytes: &[u8], header_rows: usize) -> CsvTable {
        CsvTable::parse(&decode_text(strip_bom(bytes)), header_rows)
    }

    pub fn column_index(&self, name: &str) -> Option<usize> {
        let n = normalize_header(name);
        self.columns.iter().position(|c| *c == n)
    }

    pub fn row_count(&self) -> usize {
        self.rows.len()
    }

    /// Field of row `r` by column name.
    pub fn get(&self, r: usize, column: &str) -> &str {
        static EMPTY: &str = "";
        match (self.column_index(column), self.rows.get(r)) {
            (Some(c), Some(row)) => row.get(c).map(|s| s.as_str()).unwrap_or(EMPTY),
            _ => EMPTY,
        }
    }

    /// Field by column index (safe).
    pub fn get_at(&self, r: usize, c: usize) -> &str {
        static EMPTY: &str = "";
        self.rows.get(r).and_then(|row| row.get(c)).map(|s| s.as_str()).unwrap_or(EMPTY)
    }

    pub fn get_i32(&self, r: usize, column: &str) -> i32 {
        parse_int(self.get(r, column))
    }
    pub fn get_i64(&self, r: usize, column: &str) -> i64 {
        parse_int(self.get(r, column)) as i64
    }
    pub fn get_f64(&self, r: usize, column: &str) -> f64 {
        self.get(r, column).trim().parse().unwrap_or(0.0)
    }
    pub fn get_bool(&self, r: usize, column: &str) -> bool {
        self.get_i32(r, column) != 0
    }
    pub fn get_string(&self, r: usize, column: &str) -> String {
        self.get(r, column).to_string()
    }

    /// Value of the id column of a row.
    pub fn id(&self, r: usize) -> i32 {
        self.get_i32(r, &self.id_column)
    }

    /// Row index for an id (first match).
    pub fn find_row(&self, id: i32) -> Option<usize> {
        self.rows.iter().position(|row| {
            let c = self.column_index(&self.id_column).unwrap_or(0);
            row.get(c).map(|v| parse_int(v) == id).unwrap_or(false)
        })
    }

    /// Build id → row index (first id wins, later duplicates are ignored).
    pub fn id_map(&self) -> std::collections::HashMap<i32, usize> {
        let c = self.column_index(&self.id_column).unwrap_or(0);
        let mut m = std::collections::HashMap::new();
        for (r, row) in self.rows.iter().enumerate() {
            if let Some(v) = row.get(c) {
                let s = v.trim();
                if s.is_empty() {
                    continue;
                }
                m.entry(parse_int(s)).or_insert(r);
            }
        }
        m
    }

    /// All rows whose `column` equals `value` (string compare).
    pub fn select(&self, column: &str, value: &str) -> Vec<usize> {
        let mut out = Vec::new();
        if let Some(c) = self.column_index(column) {
            for (r, row) in self.rows.iter().enumerate() {
                if row.get(c).map(|v| v.trim() == value).unwrap_or(false) {
                    out.push(r);
                }
            }
        }
        out
    }
}

fn normalize_header(s: &str) -> String {
    s.trim_matches('\u{feff}').trim().to_string()
}

fn row_is_blank(r: &[String]) -> bool {
    r.iter().all(|c| c.trim().is_empty())
}

/// `"-1"`, `"1.0"`, `" 42 "` → int; unparsable → 0.
pub fn parse_int(s: &str) -> i32 {
    let t = s.trim();
    if let Ok(v) = t.parse::<i32>() {
        return v;
    }
    if let Ok(v) = t.parse::<f64>() {
        return v as i32;
    }
    0
}

pub fn parse_f64(s: &str) -> f64 {
    s.trim().parse().unwrap_or(0.0)
}

/// RFC 4180 CSV record splitter handling quotes, embedded newlines and CRLF.
/// Works on characters so multi-byte UTF-8 text survives intact.
pub fn parse_records(text: &str) -> Vec<Vec<String>> {
    let mut records: Vec<Vec<String>> = Vec::new();
    let mut field = String::new();
    let mut record: Vec<String> = Vec::new();
    let mut in_quotes = false;
    let mut field_started = false;
    let mut chars = text.chars().peekable();
    fn end_record(records: &mut Vec<Vec<String>>, record: &mut Vec<String>, field: &mut String) {
        record.push(std::mem::take(field));
        if !row_is_blank(record) {
            records.push(std::mem::take(record));
        } else {
            record.clear();
        }
    }
    while let Some(c) = chars.next() {
        if in_quotes {
            if c == '"' {
                if chars.peek() == Some(&'"') {
                    field.push('"');
                    chars.next();
                } else {
                    in_quotes = false;
                }
            } else {
                field.push(c);
            }
            continue;
        }
        match c {
            '"' => {
                in_quotes = true;
                field_started = true;
            }
            ',' => {
                record.push(std::mem::take(&mut field));
                field_started = false;
            }
            '\r' => {
                if chars.peek() == Some(&'\n') {
                    chars.next();
                }
                end_record(&mut records, &mut record, &mut field);
                field_started = false;
            }
            '\n' => {
                end_record(&mut records, &mut record, &mut field);
                field_started = false;
            }
            _ => {
                field.push(c);
                field_started = true;
            }
        }
    }
    if field_started || !field.is_empty() || !record.is_empty() {
        record.push(field);
        if !row_is_blank(&record) {
            records.push(record);
        }
    }
    records
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_headers_and_ids() {
        let csv = "\u{feff}编号,名称\r\nID,Name\r\n1,\"a, b\"\r\n2,\"\u{4e2d}\u{6587}\"\r\n\r\n";
        let t = CsvTable::parse_bytes(csv.as_bytes(), 2);
        assert_eq!(t.columns, vec!["ID", "Name"]);
        assert_eq!(t.comments, vec!["编号", "名称"]);
        assert_eq!(t.row_count(), 2);
        assert_eq!(t.get(0, "Name"), "a, b");
        assert_eq!(t.get(1, "Name"), "中文");
        assert_eq!(t.find_row(2), Some(1));
        assert_eq!(t.id_map().len(), 2);
    }

    #[test]
    fn numeric_accessors() {
        let csv = "ID,V\n1,-3\n2, 4.9 \n3,x\n";
        let t = CsvTable::parse(csv, 1);
        assert_eq!(t.get_i32(0, "V"), -3);
        assert_eq!(t.get_i32(1, "V"), 4);
        assert_eq!(t.get_f64(1, "V"), 4.9);
        assert_eq!(t.get_i32(2, "V"), 0);
        assert_eq!(t.get(2, "Nope"), "");
    }
}
