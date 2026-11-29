const configured =
  process.env.HEALTH_URLS ??
  [
    process.env.PRODUCTION_API_HEALTH_URL,
    process.env.PRODUCTION_WEB_HEALTH_URL,
  ]
    .filter(Boolean)
    .join(",");

const urls = configured
  .split(",")
  .map((url) => url.trim())
  .filter(Boolean);

if (urls.length === 0) {
  console.log(
    "No health URLs configured. Set HEALTH_URLS or the PRODUCTION_*_HEALTH_URL repository variables.",
  );
  process.exit(0);
}

let failed = false;

for (const url of urls) {
  const startedAt = Date.now();
  try {
    const response = await fetch(url, {
      signal: AbortSignal.timeout(15_000),
      headers: { "User-Agent": "Musafir-Go uptime check" },
      cache: "no-store",
    });
    const body = await response.text();
    let parsed = null;
    try {
      parsed = JSON.parse(body);
    } catch {
      // Some endpoints may return plain text.
    }
    const ok = response.ok && (parsed?.ok !== false);
    console.log(
      JSON.stringify({
        url,
        ok,
        status: response.status,
        durationMs: Date.now() - startedAt,
        body: ok ? undefined : body.slice(0, 300),
      }),
    );
    if (!ok) failed = true;
  } catch (error) {
    failed = true;
    console.log(
      JSON.stringify({
        url,
        ok: false,
        durationMs: Date.now() - startedAt,
        error: error instanceof Error ? error.message : String(error),
      }),
    );
  }
}

if (failed) {
  process.exit(1);
}
