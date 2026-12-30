//! Intellectus: Eternity's English-comprehension model (moved here from
//! Encephalon's lexi_test on 2026-12-29). Its tokenizer, configuration, file format and a plain-Rust
//! reference forward pass.
//!
//! Intellectus is independent of Sermo by design: its own corpus
//! (`eternity/intellectus/data`), vocabulary, configuration and weights, and
//! none of Encephalon's Sermo is used here. The training is
//! `src/bin/train_intellectus.rs`, the data `src/bin/intellectus_data.rs`.
//!
//! An example is one sequence:
//!
//! ```text
//! <ctx> context <in> input <read> reading <end>
//! ```
//!
//! (`<ctx> context` only when there is a context). The model learns only the
//! reading: the loss is masked up to and including `<read>`.

use std::collections::HashMap;

pub const MAGIC: &[u8; 12] = b"INTELLECTUS1";
/// The 8-bit file (Intellectus v6, 2026-12-25): the same header and
/// vocabulary; each matrix (a tensor of two dimensions) in groups of
/// `GROUP` values, an f16 scale and then one signed byte per value (the
/// value is byte x scale); every other tensor as f16. It keeps a model of
/// ~90M parameters under GitHub's 100 MB.
pub const MAGIC8: &[u8; 12] = b"INTELLECTUS2";
pub const GROUP: usize = 64;

/// `values` as 8-bit groups: per group of `GROUP`, the f16 scale
/// (largest magnitude / 127) and the rounded bytes.
pub fn quantized(values: &[f32]) -> Vec<u8> {
    let mut out = Vec::with_capacity(values.len() + 2 * values.len().div_ceil(GROUP));
    for g in values.chunks(GROUP) {
        let top = g.iter().fold(0.0f32, |m, v| m.max(v.abs()));
        let scale = f16_to_f32(f32_to_f16(top / 127.0));
        out.extend(f32_to_f16(scale).to_le_bytes());
        for v in g {
            let q = if scale > 0.0 { (v / scale).round().clamp(-127.0, 127.0) } else { 0.0 };
            out.push(q as i8 as u8);
        }
    }
    out
}

/// The bytes of a weights file: MAGIC (f16) or MAGIC8 (8-bit matrices).
pub fn to_bytes(config: &Config, vocab: &[String], tensors: &[Vec<f32>], eight_bit: bool) -> Vec<u8> {
    let mut out = if eight_bit { MAGIC8.to_vec() } else { MAGIC.to_vec() };
    for v in [config.vocab, config.d_model, config.layers, config.heads, config.d_ff, config.context] {
        out.extend((v as u32).to_le_bytes());
    }
    for t in vocab {
        out.extend((t.len() as u32).to_le_bytes());
        out.extend(t.as_bytes());
    }
    for ((name, shape), t) in config.tensors().iter().zip(tensors) {
        assert_eq!(shape.iter().product::<usize>(), t.len(), "{name}");
        if eight_bit && shape.len() == 2 {
            out.extend(quantized(t));
        } else {
            for v in t {
                out.extend(f32_to_f16(*v).to_le_bytes());
            }
        }
    }
    out
}

pub const PAD: u32 = 0;
pub const UNK: u32 = 1;
pub const CTX: u32 = 2;
pub const IN: u32 = 3;
pub const READ: u32 = 4;
pub const END: u32 = 5;
pub const SPECIALS: [&str; 6] = ["<pad>", "<unk>", "<ctx>", "<in>", "<read>", "<end>"];
/// Marks a piece that starts a word (follows a space).
pub const MARK: char = '\u{2581}';

/// Split text into pieces: a run of letters and digits, or one other
/// character. A piece that follows whitespace (or starts the text) carries
/// MARK, so decoding can restore the spaces.
pub fn pieces(text: &str) -> Vec<String> {
    let mut out = Vec::new();
    let mut cur = String::new();
    let mut space = true;
    let flush = |cur: &mut String, out: &mut Vec<String>| {
        if !cur.is_empty() {
            out.push(std::mem::take(cur));
        }
    };
    for c in text.chars() {
        if c.is_whitespace() {
            flush(&mut cur, &mut out);
            space = true;
            continue;
        }
        let word = c.is_alphanumeric();
        let continues = word && !cur.is_empty() && cur.chars().last().is_some_and(|p| p.is_alphanumeric());
        if !continues {
            flush(&mut cur, &mut out);
            if space {
                cur.push(MARK);
            }
        }
        cur.push(c);
        space = false;
        if !word {
            flush(&mut cur, &mut out);
        }
    }
    flush(&mut cur, &mut out);
    out
}

pub struct Vocab {
    tokens: Vec<String>,
    ids: HashMap<String, u32>,
    longest: usize,
}

impl Vocab {
    pub fn new(tokens: Vec<String>) -> Self {
        let ids = tokens.iter().enumerate().map(|(i, t)| (t.clone(), i as u32)).collect();
        let longest = tokens.iter().map(|t| t.chars().count()).max().unwrap_or(1);
        Vocab { tokens, ids, longest }
    }
    pub fn len(&self) -> usize {
        self.tokens.len()
    }
    pub fn is_empty(&self) -> bool {
        self.tokens.is_empty()
    }
    pub fn tokens(&self) -> &[String] {
        &self.tokens
    }
    pub fn token(&self, id: u32) -> &str {
        self.tokens.get(id as usize).map_or("<unk>", String::as_str)
    }
    /// Whole piece if known, else the longest known prefixes in turn.
    pub fn encode(&self, text: &str) -> Vec<u32> {
        let mut out = Vec::new();
        for p in pieces(text) {
            if let Some(&id) = self.ids.get(&p) {
                out.push(id);
                continue;
            }
            let cs: Vec<char> = p.chars().collect();
            let mut i = 0;
            while i < cs.len() {
                let mut found = None;
                for j in (i + 1..=(i + self.longest).min(cs.len())).rev() {
                    let s: String = cs[i..j].iter().collect();
                    if let Some(&id) = self.ids.get(&s) {
                        found = Some((id, j));
                        break;
                    }
                }
                match found {
                    Some((id, j)) => {
                        out.push(id);
                        i = j;
                    }
                    None => {
                        out.push(UNK);
                        i += 1;
                    }
                }
            }
        }
        out
    }
    pub fn decode(&self, ids: &[u32]) -> String {
        let mut s = String::new();
        for &id in ids {
            if (id as usize) < SPECIALS.len() {
                continue;
            }
            s.push_str(self.token(id));
        }
        s.replace(MARK, " ").trim_start().to_string()
    }
}

/// One example as a token sequence, and the index of its `<read>` token.
pub fn sequence(v: &Vocab, context: &str, input: &str, reading: Option<&str>) -> (Vec<u32>, usize) {
    let mut ids = Vec::new();
    if !context.is_empty() {
        ids.push(CTX);
        ids.extend(v.encode(context));
    }
    ids.push(IN);
    ids.extend(v.encode(input));
    let read = ids.len();
    ids.push(READ);
    if let Some(r) = reading {
        ids.extend(v.encode(r));
        ids.push(END);
    }
    (ids, read)
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Config {
    pub vocab: usize,
    pub d_model: usize,
    pub layers: usize,
    pub heads: usize,
    pub d_ff: usize,
    pub context: usize,
}

impl Config {
    /// Every tensor, in file order, with its shape (Burn's layout: a linear
    /// weight is [in, out]).
    pub fn tensors(&self) -> Vec<(String, Vec<usize>)> {
        let (d, f) = (self.d_model, self.d_ff);
        let mut t = vec![("tok".to_string(), vec![self.vocab, d]), ("pos".to_string(), vec![self.context, d])];
        for l in 0..self.layers {
            for (n, s) in [
                ("ln1.g", vec![d]),
                ("ln1.b", vec![d]),
                ("qkv.w", vec![d, 3 * d]),
                ("qkv.b", vec![3 * d]),
                ("out.w", vec![d, d]),
                ("out.b", vec![d]),
                ("ln2.g", vec![d]),
                ("ln2.b", vec![d]),
                ("fc1.w", vec![d, f]),
                ("fc1.b", vec![f]),
                ("fc2.w", vec![f, d]),
                ("fc2.b", vec![d]),
            ] {
                t.push((format!("block{l}.{n}"), s));
            }
        }
        t.push(("lnf.g".to_string(), vec![d]));
        t.push(("lnf.b".to_string(), vec![d]));
        t
    }
    pub fn parameters(&self) -> usize {
        self.tensors().iter().map(|(_, s)| s.iter().product::<usize>()).sum()
    }
}

pub fn f32_to_f16(v: f32) -> u16 {
    let x = v.to_bits();
    let sign = ((x >> 16) & 0x8000) as u16;
    let exp = ((x >> 23) & 0xff) as i32;
    let man = x & 0x7f_ffff;
    if exp == 0xff {
        return sign | 0x7c00 | if man != 0 { 0x200 } else { 0 };
    }
    let e = exp - 127 + 15;
    if e >= 0x1f {
        return sign | 0x7c00;
    }
    if e <= 0 {
        if e < -10 {
            return sign;
        }
        let m = man | 0x80_0000;
        let shift = (14 - e) as u32;
        let half = 1u32 << (shift - 1);
        let rest = m & ((1 << shift) - 1);
        let mut r = m >> shift;
        if rest > half || (rest == half && r & 1 == 1) {
            r += 1;
        }
        return sign | r as u16;
    }
    let mut h = ((e as u32) << 10) | (man >> 13);
    let rest = man & 0x1fff;
    if rest > 0x1000 || (rest == 0x1000 && h & 1 == 1) {
        h += 1;
    }
    sign | h as u16
}

pub fn f16_to_f32(h: u16) -> f32 {
    let sign = ((h & 0x8000) as u32) << 16;
    let exp = ((h >> 10) & 0x1f) as u32;
    let man = (h & 0x3ff) as u32;
    let bits = if exp == 0 {
        if man == 0 {
            sign
        } else {
            let mut e = 113u32;
            let mut m = man;
            while m & 0x400 == 0 {
                m <<= 1;
                e -= 1;
            }
            sign | (e << 23) | ((m & 0x3ff) << 13)
        }
    } else if exp == 0x1f {
        sign | 0x7f80_0000 | (man << 13)
    } else {
        sign | ((exp + 112) << 23) | (man << 13)
    };
    f32::from_bits(bits)
}

/// The weights file: MAGIC, six u32 (vocab, d_model, layers, heads, d_ff,
/// context), the vocabulary (u32 length + UTF-8 each), then every tensor of
/// `Config::tensors` as f16, little-endian.
pub struct Model {
    pub config: Config,
    pub vocab: Vocab,
    weights: Vec<Vec<f32>>,
}

impl Model {
    pub fn from_bytes(b: &[u8]) -> Result<Self, String> {
        if b.len() < 36 || (&b[..12] != MAGIC && &b[..12] != MAGIC8) {
            return Err("not an Intellectus file".into());
        }
        let eight_bit = &b[..12] == MAGIC8;
        let mut at = 12;
        let u32_at = |at: &mut usize| -> Result<u32, String> {
            let s = b.get(*at..*at + 4).ok_or("truncated")?;
            *at += 4;
            Ok(u32::from_le_bytes([s[0], s[1], s[2], s[3]]))
        };
        let mut h = [0usize; 6];
        for v in &mut h {
            *v = u32_at(&mut at)? as usize;
        }
        let config = Config { vocab: h[0], d_model: h[1], layers: h[2], heads: h[3], d_ff: h[4], context: h[5] };
        let mut tokens = Vec::with_capacity(config.vocab);
        for _ in 0..config.vocab {
            let n = u32_at(&mut at)? as usize;
            let s = b.get(at..at + n).ok_or("truncated vocabulary")?;
            tokens.push(String::from_utf8(s.to_vec()).map_err(|e| e.to_string())?);
            at += n;
        }
        let mut weights = Vec::new();
        for (name, shape) in config.tensors() {
            let n: usize = shape.iter().product();
            if eight_bit && shape.len() == 2 {
                let len = n + 2 * n.div_ceil(GROUP);
                let s = b.get(at..at + len).ok_or(format!("truncated at {name}"))?;
                let mut w = Vec::with_capacity(n);
                for g in s.chunks(GROUP + 2) {
                    let scale = f16_to_f32(u16::from_le_bytes([g[0], g[1]]));
                    w.extend(g[2..].iter().map(|&q| q as i8 as f32 * scale));
                }
                weights.push(w);
                at += len;
            } else {
                let s = b.get(at..at + 2 * n).ok_or(format!("truncated at {name}"))?;
                weights.push(s.chunks_exact(2).map(|c| f16_to_f32(u16::from_le_bytes([c[0], c[1]]))).collect());
                at += 2 * n;
            }
        }
        if at != b.len() {
            return Err(format!("{} trailing bytes", b.len() - at));
        }
        Ok(Model { config, vocab: Vocab::new(tokens), weights })
    }

    /// The weights, in the file's order (`Config::tensors`).
    pub fn weights(&self) -> &[Vec<f32>] {
        &self.weights
    }

    /// Log-probabilities of the next token at every position (a reference
    /// implementation: plain loops, no cache).
    pub fn log_probs(&self, ids: &[u32]) -> Vec<Vec<f32>> {
        let c = &self.config;
        let (d, t, h) = (c.d_model, ids.len(), c.heads);
        let hd = d / h;
        let w = &self.weights;
        let mut x: Vec<Vec<f32>> =
            ids.iter().enumerate().map(|(p, &id)| (0..d).map(|j| w[0][id as usize * d + j] + w[1][p * d + j]).collect()).collect();
        let norm = |v: &[f32], g: &[f32], b: &[f32]| -> Vec<f32> {
            let n = v.len() as f32;
            let mean = v.iter().sum::<f32>() / n;
            let var = v.iter().map(|a| (a - mean) * (a - mean)).sum::<f32>() / n;
            let inv = 1.0 / (var + 1e-5).sqrt();
            v.iter().zip(g).zip(b).map(|((a, g), b)| (a - mean) * inv * g + b).collect()
        };
        let lin = |v: &[f32], wt: &[f32], b: &[f32]| -> Vec<f32> {
            let o = b.len();
            let mut y = b.to_vec();
            for (i, a) in v.iter().enumerate() {
                let row = &wt[i * o..(i + 1) * o];
                for (y, r) in y.iter_mut().zip(row) {
                    *y += a * r;
                }
            }
            y
        };
        let gelu = |a: f32| 0.5 * a * (1.0 + ((2.0 / std::f32::consts::PI).sqrt() * (a + 0.044715 * a * a * a)).tanh());
        for l in 0..c.layers {
            let k = 2 + l * 12;
            let qkv: Vec<Vec<f32>> = x.iter().map(|v| lin(&norm(v, &w[k], &w[k + 1]), &w[k + 2], &w[k + 3])).collect();
            let mut att = vec![vec![0.0f32; d]; t];
            for head in 0..h {
                for i in 0..t {
                    let q = &qkv[i][head * hd..(head + 1) * hd];
                    let scores: Vec<f32> = (0..=i)
                        .map(|j| q.iter().zip(&qkv[j][d + head * hd..d + (head + 1) * hd]).map(|(a, b)| a * b).sum::<f32>() / (hd as f32).sqrt())
                        .collect();
                    let m = scores.iter().cloned().fold(f32::MIN, f32::max);
                    let e: Vec<f32> = scores.iter().map(|s| (s - m).exp()).collect();
                    let z: f32 = e.iter().sum();
                    for (j, e) in e.iter().enumerate() {
                        for q in 0..hd {
                            att[i][head * hd + q] += e / z * qkv[j][2 * d + head * hd + q];
                        }
                    }
                }
            }
            for i in 0..t {
                let o = lin(&att[i], &w[k + 4], &w[k + 5]);
                for (a, b) in x[i].iter_mut().zip(&o) {
                    *a += b;
                }
                let f: Vec<f32> = lin(&norm(&x[i], &w[k + 6], &w[k + 7]), &w[k + 8], &w[k + 9]).into_iter().map(gelu).collect();
                let f = lin(&f, &w[k + 10], &w[k + 11]);
                for (a, b) in x[i].iter_mut().zip(&f) {
                    *a += b;
                }
            }
        }
        let last = w.len() - 2;
        x.iter()
            .map(|v| {
                let n = norm(v, &w[last], &w[last + 1]);
                let logits: Vec<f32> = (0..c.vocab).map(|r| n.iter().zip(&w[0][r * d..(r + 1) * d]).map(|(a, b)| a * b).sum()).collect();
                let m = logits.iter().cloned().fold(f32::MIN, f32::max);
                let z = logits.iter().map(|l| (l - m).exp()).sum::<f32>().ln() + m;
                logits.into_iter().map(|l| l - z).collect()
            })
            .collect()
    }
}

fn layer_norm(v: &[f32], g: &[f32], b: &[f32]) -> Vec<f32> {
    let n = v.len() as f32;
    let mean = v.iter().sum::<f32>() / n;
    let var = v.iter().map(|a| (a - mean) * (a - mean)).sum::<f32>() / n;
    let inv = 1.0 / (var + 1e-5).sqrt();
    v.iter().zip(g).zip(b).map(|((a, g), b)| (a - mean) * inv * g + b).collect()
}

fn linear(v: &[f32], wt: &[f32], b: &[f32]) -> Vec<f32> {
    let o = b.len();
    let mut y = b.to_vec();
    for (i, a) in v.iter().enumerate() {
        let row = &wt[i * o..(i + 1) * o];
        for (y, r) in y.iter_mut().zip(row) {
            *y += a * r;
        }
    }
    y
}

fn gelu(a: f32) -> f32 {
    0.5 * a * (1.0 + ((2.0 / std::f32::consts::PI).sqrt() * (a + 0.044715 * a * a * a)).tanh())
}

/// Keys and values of every position decoded so far, per layer.
#[derive(Default)]
pub struct Cache {
    keys: Vec<Vec<Vec<f32>>>,
    values: Vec<Vec<Vec<f32>>>,
}

impl Model {
    /// One position through the network, extending the cache: the final
    /// hidden state (after the last layer norm). The same arithmetic as
    /// `log_probs`, which `cached_decoding_matches_the_reference` pins.
    pub fn step(&self, id: u32, cache: &mut Cache) -> Vec<f32> {
        let c = &self.config;
        let (d, h) = (c.d_model, c.heads);
        let hd = d / h;
        let w = &self.weights;
        if cache.keys.is_empty() {
            cache.keys = vec![Vec::new(); c.layers];
            cache.values = vec![Vec::new(); c.layers];
        }
        let p = cache.keys[0].len();
        let mut x: Vec<f32> = (0..d).map(|j| w[0][id as usize * d + j] + w[1][p * d + j]).collect();
        for l in 0..c.layers {
            let k = 2 + l * 12;
            let qkv = linear(&layer_norm(&x, &w[k], &w[k + 1]), &w[k + 2], &w[k + 3]);
            cache.keys[l].push(qkv[d..2 * d].to_vec());
            cache.values[l].push(qkv[2 * d..].to_vec());
            let mut att = vec![0.0f32; d];
            for head in 0..h {
                let q = &qkv[head * hd..(head + 1) * hd];
                let scores: Vec<f32> = cache.keys[l]
                    .iter()
                    .map(|key| q.iter().zip(&key[head * hd..(head + 1) * hd]).map(|(a, b)| a * b).sum::<f32>() / (hd as f32).sqrt())
                    .collect();
                let m = scores.iter().cloned().fold(f32::MIN, f32::max);
                let e: Vec<f32> = scores.iter().map(|s| (s - m).exp()).collect();
                let z: f32 = e.iter().sum();
                for (j, e) in e.iter().enumerate() {
                    let v = &cache.values[l][j];
                    for q in 0..hd {
                        att[head * hd + q] += e / z * v[head * hd + q];
                    }
                }
            }
            let o = linear(&att, &w[k + 4], &w[k + 5]);
            for (a, b) in x.iter_mut().zip(&o) {
                *a += b;
            }
            let f: Vec<f32> = linear(&layer_norm(&x, &w[k + 6], &w[k + 7]), &w[k + 8], &w[k + 9]).into_iter().map(gelu).collect();
            let f = linear(&f, &w[k + 10], &w[k + 11]);
            for (a, b) in x.iter_mut().zip(&f) {
                *a += b;
            }
        }
        let last = w.len() - 2;
        layer_norm(&x, &w[last], &w[last + 1])
    }

    /// The next token's logits after a hidden state (tied to the embedding).
    pub fn logits(&self, hidden: &[f32]) -> Vec<f32> {
        let d = self.config.d_model;
        (0..self.config.vocab)
            .map(|r| hidden.iter().zip(&self.weights[0][r * d..(r + 1) * d]).map(|(a, b)| a * b).sum())
            .collect()
    }

    /// The next token's log-probabilities after a hidden state, summed in
    /// the order the Eternity Edition's Ada port sums them (its
    /// Sermo.Models.Log_Probs_Of), so the two choose the same token.
    pub fn next_log_probs(&self, hidden: &[f32]) -> Vec<f32> {
        let l = self.logits(hidden);
        let max = l.iter().cloned().fold(f32::MIN, f32::max);
        let mut sum = (l[0] - max).exp();
        for v in &l[1..] {
            sum += (v - max).exp();
        }
        let z = sum.ln() + max;
        l.into_iter().map(|v| v - z).collect()
    }

    /// The most likely next token after a hidden state (ties to the lower id).
    pub fn argmax(&self, hidden: &[f32]) -> u32 {
        let l = self.next_log_probs(hidden);
        (0..l.len()).fold(0, |b, i| if l[i] > l[b] { i } else { b }) as u32
    }

    /// Greedy decoding after `prompt` (which ends with `<read>`): the tokens
    /// up to, not including, `<end>`, stopping at `max` tokens or the context.
    pub fn greedy(&self, prompt: &[u32], max: usize) -> Vec<u32> {
        let mut cache = Cache::default();
        let mut hidden = Vec::new();
        for &id in prompt {
            hidden = self.step(id, &mut cache);
        }
        let mut out = Vec::new();
        while out.len() < max && prompt.len() + out.len() < self.config.context {
            let next = self.argmax(&hidden);
            if next == END {
                break;
            }
            out.push(next);
            if prompt.len() + out.len() >= self.config.context {
                break;
            }
            hidden = self.step(next, &mut cache);
        }
        out
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn pieces_mark_word_starts() {
        assert_eq!(pieces("I saw it."), vec!["▁I", "▁saw", "▁it", "."]);
        assert_eq!(pieces("Tom's \"cat\""), vec!["▁Tom", "'", "s", "▁\"", "cat", "\""]);
    }

    #[test]
    fn decode_restores_the_text() {
        let toks: Vec<String> = SPECIALS.iter().map(|s| s.to_string()).chain(
            ["▁I", "▁saw", "▁it", ".", "▁Tom", "'", "s", "▁\"", "cat", "\"", "▁", "x"].iter().map(|s| s.to_string()),
        ).collect();
        let v = Vocab::new(toks);
        for s in ["I saw it.", "Tom's \"cat\""] {
            assert_eq!(v.decode(&v.encode(s)), s);
        }
    }

    /// A small model with fixed pseudo-random weights, written to the file
    /// format and read back.
    fn tiny() -> Model {
        let config = Config { vocab: 12, d_model: 8, layers: 2, heads: 2, d_ff: 16, context: 16 };
        let mut b = MAGIC.to_vec();
        for v in [config.vocab, config.d_model, config.layers, config.heads, config.d_ff, config.context] {
            b.extend((v as u32).to_le_bytes());
        }
        for i in 0..config.vocab {
            let t = format!("t{i}");
            b.extend((t.len() as u32).to_le_bytes());
            b.extend(t.as_bytes());
        }
        let mut x: u32 = 12345;
        for (_, shape) in config.tensors() {
            for _ in 0..shape.iter().product::<usize>() {
                x = x.wrapping_mul(1_103_515_245).wrapping_add(12345);
                let v = ((x >> 16) as f32 / 65536.0 - 0.5) * 1.5;
                b.extend(f32_to_f16(v).to_le_bytes());
            }
        }
        Model::from_bytes(&b).unwrap()
    }

    #[test]
    fn cached_decoding_matches_the_reference() {
        let m = tiny();
        let prompt = [IN, 7, 9, 6, READ];
        let got = m.greedy(&prompt, 8);
        // The reference: recompute everything and take the last position's argmax.
        let mut ids = prompt.to_vec();
        let mut want = Vec::new();
        while want.len() < 8 && ids.len() < m.config.context {
            let lp = m.log_probs(&ids);
            let last = lp.last().unwrap();
            let next = (0..last.len()).fold(0, |b, i| if last[i] > last[b] { i } else { b }) as u32;
            if next == END {
                break;
            }
            want.push(next);
            ids.push(next);
        }
        assert!(!want.is_empty());
        assert_eq!(got, want);
    }

    #[test]
    fn cached_steps_give_the_reference_distribution() {
        let m = tiny();
        let ids = [IN, 7, 9, 6, READ, 8, 10, 11, 6];
        let reference = m.log_probs(&ids);
        let mut cache = Cache::default();
        for (i, &id) in ids.iter().enumerate() {
            let l = m.logits(&m.step(id, &mut cache));
            let mx = l.iter().cloned().fold(f32::MIN, f32::max);
            let z = l.iter().map(|v| (v - mx).exp()).sum::<f32>().ln() + mx;
            for (a, b) in l.iter().map(|v| v - z).zip(&reference[i]) {
                assert!((a - b).abs() < 1e-4, "position {i}: {a} vs {b}");
            }
        }
    }

    /// The 8-bit file reads back within half a step of each group's scale,
    /// and the model it gives answers as the f16 one does.
    #[test]
    fn eight_bit_round_trip() {
        let m = tiny();
        let tokens: Vec<String> = (0..m.config.vocab).map(|i| format!("t{i}")).collect();
        let b = to_bytes(&m.config, &tokens, m.weights(), true);
        assert_eq!(&b[..12], MAGIC8);
        let q = Model::from_bytes(&b).unwrap();
        for ((name, shape), (a, w)) in m.config.tensors().iter().zip(m.weights().iter().zip(q.weights())) {
            let top = a.iter().fold(0.0f32, |x, v| x.max(v.abs()));
            for (x, y) in a.iter().zip(w) {
                let bound = if shape.len() == 2 { top / 127.0 * 0.51 + 1e-3 } else { 1e-3 * x.abs() + 1e-7 };
                assert!((x - y).abs() <= bound, "{name}: {x} vs {y}");
            }
        }
        let prompt = [IN, 7, 9, 6, READ];
        assert_eq!(q.greedy(&prompt, 8), m.greedy(&prompt, 8));
        // The f16 writer gives back the same file it read.
        let f16 = to_bytes(&m.config, &tokens, m.weights(), false);
        assert_eq!(Model::from_bytes(&f16).unwrap().weights(), m.weights());
    }

    #[test]
    fn f16_round_trip() {
        for v in [0.0f32, 1.0, -2.5, 0.000_1, 65504.0, 1e-7] {
            let back = f16_to_f32(f32_to_f16(v));
            assert!((back - v).abs() <= v.abs() * 1e-3 + 1e-7, "{v} -> {back}");
        }
    }
}
