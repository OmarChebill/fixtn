import { HttpError } from './http.js';

export function cleanImage(buf) {
  if (buf.length > 4 && buf.readUInt16BE(0) === 0xffd8) return { mime: 'image/jpeg', data: cleanJpeg(buf) };
  if (buf.length > 8 && buf.readUInt32BE(0) === 0x89504e47) return { mime: 'image/png', data: cleanPng(buf) };
  throw new HttpError(415, 'Format non accepté : utilisez une photo JPEG ou PNG.');
}

const damaged = () => new HttpError(400, 'Photo illisible ou endommagée.');

function cleanJpeg(buf) {
  const kept = [];
  let orientation = 1;
  let i = 2;
  for (;;) {
    if (i + 4 > buf.length || buf[i] !== 0xff) throw damaged();
    const marker = buf[i + 1];
    if (marker === 0xff) { i++; continue; }
    const end = i + 2 + buf.readUInt16BE(i + 2);
    if (end > buf.length) throw damaged();
    if (marker === 0xda) break;
    const isApp = marker >= 0xe1 && marker <= 0xef;
    if (marker === 0xe1) orientation = readOrientation(buf.subarray(i + 4, end)) ?? orientation;
    const isColor = (marker === 0xe2 && buf.toString('latin1', i + 4, i + 15) === 'ICC_PROFILE') || marker === 0xee;
    if ((!isApp || isColor) && marker !== 0xfe) kept.push(buf.subarray(i, end));
    i = end;
  }
  const eoi = findEnd(buf, i);
  const head = [Buffer.from([0xff, 0xd8])];
  if (orientation !== 1) head.push(orientationSegment(orientation));
  return Buffer.concat([...head, ...kept, buf.subarray(i, eoi)]);
}

function findEnd(buf, start) {
  let i = start;
  while (i + 1 < buf.length) {
    if (buf[i] !== 0xff) { i++; continue; }
    const m = buf[i + 1];
    if (m === 0xd9) return i + 2;
    if (m === 0xff) i++;
    else if (m === 0x00 || (m >= 0xd0 && m <= 0xd7)) i += 2;
    else if ([0xda, 0xc4, 0xdb, 0xdd].includes(m) && i + 4 <= buf.length) i += 2 + buf.readUInt16BE(i + 2);
    else throw damaged();
  }
  throw damaged();
}

function readOrientation(exif) {
  if (exif.toString('latin1', 0, 6) !== 'Exif\0\0') return null;
  try {
    const t = exif.subarray(6);
    const le = t.toString('latin1', 0, 2) === 'II';
    const u16 = (o) => (le ? t.readUInt16LE(o) : t.readUInt16BE(o));
    const ifd = le ? t.readUInt32LE(4) : t.readUInt32BE(4);
    for (let n = 0; n < u16(ifd); n++) {
      const entry = ifd + 2 + n * 12;
      if (u16(entry) === 0x0112) {
        const v = u16(entry + 8);
        return v >= 1 && v <= 8 ? v : null;
      }
    }
  } catch {}
  return null;
}

function orientationSegment(value) {
  const body = Buffer.concat([
    Buffer.from('Exif\0\0MM\0*', 'latin1'),
    Buffer.from([0, 0, 0, 8, 0, 1, 0x01, 0x12, 0, 3, 0, 0, 0, 1, 0, value, 0, 0, 0, 0, 0, 0]),
  ]);
  const head = Buffer.from([0xff, 0xe1, 0, 0]);
  head.writeUInt16BE(body.length + 2, 2);
  return Buffer.concat([head, body]);
}

function cleanPng(buf) {
  const keep = new Set(['IHDR', 'PLTE', 'IDAT', 'IEND', 'tRNS', 'gAMA', 'cHRM', 'sRGB', 'iCCP', 'sBIT']);
  const out = [buf.subarray(0, 8)];
  let i = 8;
  while (i + 12 <= buf.length) {
    const end = i + 12 + buf.readUInt32BE(i);
    if (end > buf.length) throw damaged();
    const type = buf.toString('latin1', i + 4, i + 8);
    if (keep.has(type)) out.push(buf.subarray(i, end));
    if (type === 'IEND') return Buffer.concat(out);
    i = end;
  }
  throw damaged();
}
