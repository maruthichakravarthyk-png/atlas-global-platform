PRAGMA foreign_keys=ON;
CREATE TABLE IF NOT EXISTS pages(id INTEGER PRIMARY KEY AUTOINCREMENT,url TEXT NOT NULL UNIQUE,title TEXT NOT NULL,description TEXT NOT NULL DEFAULT '',content TEXT NOT NULL,domain TEXT NOT NULL,language TEXT NOT NULL DEFAULT 'und',indexed_at TEXT NOT NULL DEFAULT(datetime('now')));
CREATE INDEX IF NOT EXISTS pages_domain_idx ON pages(domain);
CREATE INDEX IF NOT EXISTS pages_indexed_at_idx ON pages(indexed_at);
CREATE VIRTUAL TABLE IF NOT EXISTS pages_fts USING fts5(title,description,content,url UNINDEXED,content='pages',content_rowid='id',tokenize='unicode61 remove_diacritics 2');
CREATE TRIGGER IF NOT EXISTS pages_ai AFTER INSERT ON pages BEGIN INSERT INTO pages_fts(rowid,title,description,content,url) VALUES(new.id,new.title,new.description,new.content,new.url); END;
CREATE TRIGGER IF NOT EXISTS pages_ad AFTER DELETE ON pages BEGIN INSERT INTO pages_fts(pages_fts,rowid,title,description,content,url) VALUES('delete',old.id,old.title,old.description,old.content,old.url); END;
CREATE TRIGGER IF NOT EXISTS pages_au AFTER UPDATE ON pages BEGIN INSERT INTO pages_fts(pages_fts,rowid,title,description,content,url) VALUES('delete',old.id,old.title,old.description,old.content,old.url); INSERT INTO pages_fts(rowid,title,description,content,url) VALUES(new.id,new.title,new.description,new.content,new.url); END;