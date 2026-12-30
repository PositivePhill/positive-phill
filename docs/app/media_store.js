(function () {
  const dbName = "positive_phill_media";
  const storeName = "files";

  function openDb() {
    return new Promise(function (resolve, reject) {
      const req = indexedDB.open(dbName, 1);
      req.onupgradeneeded = function () {
        const db = req.result;
        if (!db.objectStoreNames.contains(storeName)) {
          db.createObjectStore(storeName);
        }
      };
      req.onsuccess = function () {
        resolve(req.result);
      };
      req.onerror = function () {
        reject(req.error);
      };
    });
  }

  window.ppMedia = {
    save: async function (kind, bytes, mime) {
      const db = await openDb();
      await new Promise(function (resolve, reject) {
        const tx = db.transaction(storeName, "readwrite");
        tx.objectStore(storeName).put({ mime: mime, bytes: bytes }, kind);
        tx.oncomplete = resolve;
        tx.onerror = function () {
          reject(tx.error);
        };
      });
    },
    loadUrl: async function (kind) {
      const db = await openDb();
      const row = await new Promise(function (resolve, reject) {
        const tx = db.transaction(storeName, "readonly");
        const req = tx.objectStore(storeName).get(kind);
        req.onsuccess = function () {
          resolve(req.result || null);
        };
        req.onerror = function () {
          reject(req.error);
        };
      });
      if (!row || !row.bytes) return null;
      const blob = new Blob([row.bytes], {
        type: row.mime || "application/octet-stream",
      });
      return URL.createObjectURL(blob);
    },
    revokeUrl: function (url) {
      if (url) URL.revokeObjectURL(url);
    },
    clear: async function (kind) {
      const db = await openDb();
      await new Promise(function (resolve, reject) {
        const tx = db.transaction(storeName, "readwrite");
        tx.objectStore(storeName).delete(kind);
        tx.oncomplete = resolve;
        tx.onerror = function () {
          reject(tx.error);
        };
      });
    },
  };
})();
