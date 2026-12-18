// En küçük geçerli DOCX (sıkıştırmasız ZIP): sahte servislerdeki örnek şablonlar için. Bağımlılık yok.
// Kullanım: docx(["<w:p>…</w:p>", …]) → Buffer
const CRC = new Int32Array(256).map((_, n) => {
	let c = n;
	for (let k = 0; k < 8; k++) { c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; }
	return c;
});
function crc32(buf) {
	let c = -1;
	for (const b of buf) { c = CRC[(c ^ b) & 0xff] ^ (c >>> 8); }
	return (c ^ -1) >>> 0;
}
/** @param {Array<[string, string]>} aFiles [ad, metin] @returns {Buffer} ZIP (STORE) */
export function zip(aFiles) {
	const local = [], central = [];
	let offset = 0;
	for (const [name, text] of aFiles) {
		const data = Buffer.from(text, "utf8"), fname = Buffer.from(name, "utf8"), crc = crc32(data);
		const head = Buffer.alloc(30);
		head.writeUInt32LE(0x04034b50, 0); head.writeUInt16LE(20, 4); head.writeUInt16LE(0x0800, 6);
		head.writeUInt32LE(crc, 14); head.writeUInt32LE(data.length, 18); head.writeUInt32LE(data.length, 22);
		head.writeUInt16LE(fname.length, 26);
		const cen = Buffer.alloc(46);
		cen.writeUInt32LE(0x02014b50, 0); cen.writeUInt16LE(20, 4); cen.writeUInt16LE(20, 6); cen.writeUInt16LE(0x0800, 8);
		cen.writeUInt32LE(crc, 16); cen.writeUInt32LE(data.length, 20); cen.writeUInt32LE(data.length, 24);
		cen.writeUInt16LE(fname.length, 28); cen.writeUInt32LE(offset, 42);
		local.push(head, fname, data);
		central.push(cen, fname);
		offset += head.length + fname.length + data.length;
	}
	const cenBuf = Buffer.concat(central), end = Buffer.alloc(22);
	end.writeUInt32LE(0x06054b50, 0); end.writeUInt16LE(aFiles.length, 8); end.writeUInt16LE(aFiles.length, 10);
	end.writeUInt32LE(cenBuf.length, 12); end.writeUInt32LE(offset, 16);
	return Buffer.concat([...local, cenBuf, end]);
}
const W = "http://schemas.openxmlformats.org/wordprocessingml/2006/main";
/** @param {string[]} aParas WordprocessingML paragrafları @returns {Buffer} DOCX */
export function docx(aParas) {
	return zip([
		["[Content_Types].xml", '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>' +
			'<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">' +
			'<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>' +
			'<Default Extension="xml" ContentType="application/xml"/>' +
			'<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>' +
			"</Types>"],
		["_rels/.rels", '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>' +
			'<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">' +
			'<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>' +
			"</Relationships>"],
		["word/document.xml", `<?xml version="1.0" encoding="UTF-8" standalone="yes"?><w:document xmlns:w="${W}"><w:body>` +
			aParas.join("") + "</w:body></w:document>"]
	]);
}
