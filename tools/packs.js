/* Godot requests the native PCK and WebAssembly by their stable names.
 * Their parts are same-origin, content-addressed compressed binary data.
 * Read at most four in flight per resource and reject incomplete reads. */
globalThis.WhalefallPackages = (() => {
    'use strict';
    const files = __WHALEFALL_MANIFEST__;
    const own = (obj, key) => Object.prototype.hasOwnProperty.call(obj, key);

    async function part(name, expectedLength, signal) {
        const response = await fetch('./' + name, {signal});
        if (!response.ok) throw new Error('无法加载资源 ' + name + ' (' + response.status + ')');
        const bytes = new Uint8Array(await response.arrayBuffer());
        if (bytes.byteLength !== expectedLength) throw new Error('资源不完整 ' + name);
        return bytes;
    }

    async function load(file) {
        if (!own(files, file)) return fetch(file);
        const entry = files[file];
        const abort = new AbortController();
        let index = 0;
        const stream = new ReadableStream({
            async pull(controller) {
                if (index >= entry.pieces.length) return controller.close();
                const group = entry.pieces.slice(index, index + 4);
                index += group.length;
                try {
                    const pieces = await Promise.all(group.map(([name, size]) => part(name, size, abort.signal)));
                    for (const piece of pieces) controller.enqueue(piece);
                } catch (error) {
                    abort.abort();
                    throw error;
                }
            },
            cancel() { abort.abort(); }
        });
        const decoded = entry.encoding === 'xz'
            ? new globalThis['xz-decompress'].XzReadableStream(stream)
            : stream.pipeThrough(new DecompressionStream('gzip'));
        return new Response(decoded, {
            headers: {'Content-Type': entry.type, 'Content-Length': String(entry.size)}
        });
    }
    return {load};
})();
