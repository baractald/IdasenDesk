const SECURITY_HEADERS = {
  "X-Content-Type-Options": "nosniff",
  "X-Frame-Options": "DENY",
  "Referrer-Policy": "strict-origin-when-cross-origin"
};

const CURRENT_VERSION = "1.0.1";

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (url.pathname === "/download" || url.pathname === "/download/") {
      const dmgUrl = new URL("/downloads/IdasenDesk.dmg", url.origin);
      const assetResponse = await env.ASSETS.fetch(new Request(dmgUrl, request));

      if (!assetResponse.ok) {
        return new Response("Installer not found", { status: 404 });
      }

      const headers = new Headers(assetResponse.headers);
      headers.set("Content-Type", "application/x-apple-diskimage");
      headers.set(
        "Content-Disposition",
        `attachment; filename="IdasenDesk-${CURRENT_VERSION}.dmg"`
      );
      headers.set("Cache-Control", "public, max-age=3600");
      for (const [key, value] of Object.entries(SECURITY_HEADERS)) {
        headers.set(key, value);
      }

      return new Response(assetResponse.body, {
        status: assetResponse.status,
        statusText: assetResponse.statusText,
        headers
      });
    }

    const response = await env.ASSETS.fetch(request);
    const headers = new Headers(response.headers);
    for (const [key, value] of Object.entries(SECURITY_HEADERS)) {
      headers.set(key, value);
    }

    return new Response(response.body, {
      status: response.status,
      statusText: response.statusText,
      headers
    });
  }
};
