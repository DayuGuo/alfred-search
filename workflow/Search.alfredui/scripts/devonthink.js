// Invoked by osascript with argv. Never read document bodies during a search.
function run(argv) {
    const dt = Application("com.devon-technologies.think");
    if (!dt.running()) return JSON.stringify({ rows: [], note: "DEVONthink 未运行" });
    if (argv[0] === "export") {
        const record = dt.getRecordWithUuid(argv[1]);
        if (!record || !record.exists() || !record.filename() ||
            ["group", "smart group", "feed"].includes(record.recordType())) throw Error("Unavailable record");
        return dt.export({record: record, to: argv[2], storage: false});
    }
    if (!dt.databases.length) return JSON.stringify({rows: [], note: "DEVONthink 未打开数据库"});
    const hits = dt.search(argv[1]) || [];
    const rows = [];
    for (const r of hits.slice(0, 32)) {
        const filename = r.filename();
        if (!filename) continue;
        const reference = r.referenceURL();
        const item = /^x-devonthink-item:\/\/([0-9a-f-]{36})(?:[/?#]|$)/i.exec(reference);
        const uuid = item ? item[1] : r.uuid();
        rows.push({
            title: r.name() || filename, filename: filename,
            path: r.indexed() ? (r.path() || "") : "",
            reference: reference, score: Number(r.score()) || 0, uuid: uuid, location: r.location() || "/"
        });
    }
    return JSON.stringify({rows: rows});
}
