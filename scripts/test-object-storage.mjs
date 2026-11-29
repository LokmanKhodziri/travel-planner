import { Files } from "files-sdk";
import { neon } from "files-sdk/neon";

const bucket = process.env.NEON_OBJECT_STORAGE_BUCKET ?? "uploads";
const key = "tests/neon-upload-check.txt";
const contents = `Musafir-Go Neon Object Storage check\nUploaded: ${new Date().toISOString()}\n`;

const files = new Files({ adapter: neon({ bucket }) });

await files.upload(key, contents, {
  contentType: "text/plain; charset=utf-8",
});

const list = await files.list({ prefix: "tests/" });
const downloaded = await files.download(key);
const text = await downloaded.text();

console.log(
  JSON.stringify(
    {
      bucket,
      key,
      listedKeys: list.items.map((item) => item.key),
      size: downloaded.size,
      contentType: downloaded.type,
      contents: text,
    },
    null,
    2,
  ),
);
