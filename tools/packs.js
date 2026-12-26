/* Two same-origin, compressed resources for the single-threaded Web export.
 * The generated scripts pass their bytes to accept(). Each one is discarded
 * as soon as it decodes. The Godot loader still receives the native headers.
 */
globalThis.WhalefallPackages = (() => {
    'use strict';
    const files = __WHALEFALL_MANIFEST__;
    const receivers = new Map();
    const own = (obj, key) => Object.prototype.hasOwnProperty.call(obj, key);
    // RFC 1924 alphabet, identical to Python's b85encode. It uses no double
    // quotes or backslashes, so each part stays an ordinary JS string.
    const digits = new Int16Array(128).fill(-1);
    const alphabet = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz!#$%&()*+-;<=>?@^_`{|}~';
    for (let i = 0; i < alphabet.length; ++i) digits[alphabet.charCodeAt(i)] = i;

    function decode(data, length) {
        if (data.length !== Math.ceil(length * 5 / 4)) throw Error('asset length mismatch');
        const bytes = new Uint8Array(length);
        let cursor = 0;
        for (let start = 0; start < data.length; start += 5) {
            let word = 0;
            for (let i = start; i < start + 5; ++i) {
                const digit = i < data.length ? digits[data.charCodeAt(i)] : 84;
                if (!(digit >= 0)) throw Error('invalid asset digit');
                word = word * 85 + digit;
            }
            if (word > 0xffffffff) throw Error('invalid asset group');
            bytes[cursor++] = word >>> 24;
            if (cursor < length) bytes[cursor++] = word >>> 16;
            if (cursor < length) bytes[cursor++] = word >>> 8;
            if (cursor < length) bytes[cursor++] = word;
        }
        return bytes;
    }

    function accept(name, data) {
        const receive = receivers.get(name);
        if (receive) receive(data);
    }

    function part(name, expectedLength) {
        return new Promise((resolve, reject) => {
            const script = document.createElement('script');
            const close = () => {
                receivers.delete(name);
                script.remove();
            };
            const fail = () => {
                close();
                reject(new Error('无法加载资源 ' + name));
            };
            receivers.set(name, data => {
                try {
                    const bytes = decode(data, expectedLength);
                    close();
                    resolve(bytes);
                } catch (error) {
                    fail();
                }
            });
            script.onerror = fail;
            script.onload = () => { if (receivers.has(name)) fail(); };
            script.src = './' + name;
            document.head.appendChild(script);
        });
    }

    async function load(file) {
        if (!own(files, file)) return fetch(file);
        const entry = files[file];
        let index = 0;
        const stream = new ReadableStream({
            async pull(controller) {
                if (index >= entry.pieces.length) return controller.close();
                // Bounded downloads: four scripts per stream in parallel.
                const group = entry.pieces.slice(index, index + 4);
                index += group.length;
                const data = await Promise.all(group.map(([name, size]) => part(name, size)));
                for (const bytes of data) controller.enqueue(bytes);
            },
        });
        return new Response(stream.pipeThrough(new DecompressionStream('gzip')), {
            headers: {'Content-Type': entry.type, 'Content-Length': String(entry.size)},
        });
    }
    return {accept, load};
})();
