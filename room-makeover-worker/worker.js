const MODEL = "@cf/black-forest-labs/flux-2-klein-4b";
const MAX_EDGE = 511;
const MAX_BODY_BYTES = 1024 * 1024;
const MAX_PROMPT_LENGTH = 1000;
const FRAME_MARKERS = new Set([
  0xc0, 0xc1, 0xc2, 0xc3, 0xc5, 0xc6, 0xc7,
  0xc9, 0xca, 0xcb, 0xcd, 0xce, 0xcf,
]);

function json(body, status = 200, headers = {}) {
  return Response.json(body, {
    status,
    headers: { "Cache-Control": "no-store", ...headers },
  });
}

function jpegDimensions(buffer) {
  const bytes = new Uint8Array(buffer);
  if (bytes[0] !== 0xff || bytes[1] !== 0xd8) return;

  let offset = 2;
  const view = new DataView(buffer);
  while (offset + 1 < bytes.length && bytes[offset] === 0xff) {
    while (bytes[offset] === 0xff) offset++;
    const marker = bytes[offset++];
    if (marker === 0xda || marker === 0xd9 || offset + 2 > bytes.length) return;

    const length = view.getUint16(offset);
    if (length < 2 || offset + length > bytes.length) return;

    if (FRAME_MARKERS.has(marker)) {
      if (length < 8) return;
      return {
        height: view.getUint16(offset + 3),
        width: view.getUint16(offset + 5),
      };
    }
    offset += length;
  }
}

export default {
  async fetch(request, env) {
    const path = new URL(request.url).pathname;
    if (path === "/health" && request.method === "GET") return json({ ok: true });
    if (path !== "/v1/makeover") return json({ error: "Not found." }, 404);
    if (request.method !== "POST") {
      return json({ error: "Use POST." }, 405, { Allow: "POST" });
    }
    if (!env.PREVIEW_TOKEN) return json({ error: "Preview is disabled." }, 503);
    if (request.headers.get("Authorization") !== `Bearer ${env.PREVIEW_TOKEN}`) {
      return json({ error: "Invalid preview token." }, 401);
    }

    const contentType = request.headers.get("Content-Type");
    if (!request.body || !contentType?.toLowerCase().startsWith("multipart/form-data;")) {
      return json({ error: "Send a multipart form with image and prompt." }, 415);
    }
    if (Number(request.headers.get("Content-Length")) > MAX_BODY_BYTES) {
      return json({ error: "Upload exceeds 1 MiB." }, 413);
    }

    let bytesRead = 0;
    const bounded = request.body.pipeThrough(new TransformStream({
      transform(chunk, controller) {
        bytesRead += chunk.byteLength;
        if (bytesRead > MAX_BODY_BYTES) throw new Error("Upload exceeds 1 MiB");
        controller.enqueue(chunk);
      },
    }));

    let fields;
    try {
      fields = await new Response(bounded, {
        headers: { "Content-Type": contentType },
      }).formData();
    } catch {
      return bytesRead > MAX_BODY_BYTES
        ? json({ error: "Upload exceeds 1 MiB." }, 413)
        : json({ error: "Invalid multipart upload." }, 400);
    }

    const photo = fields.get("image");
    const prompt = fields.get("prompt");
    if (!(photo instanceof File) || photo.type !== "image/jpeg") {
      return json({ error: "Upload a JPEG in the image field." }, 415);
    }
    if (typeof prompt !== "string" || !prompt.trim() || prompt.length > MAX_PROMPT_LENGTH) {
      return json({ error: "Provide a prompt of up to 1000 characters." }, 400);
    }

    const size = jpegDimensions(await photo.arrayBuffer());
    if (!size?.width || !size.height) return json({ error: "Invalid JPEG." }, 400);
    if (Math.max(size.width, size.height) > MAX_EDGE) {
      return json({ error: "Resize the JPEG to 511 pixels or less on its longest edge." }, 422);
    }

    const modelForm = new FormData();
    modelForm.set("input_image_0", photo, "room.jpg");
    modelForm.set("prompt", [
      "Edit the supplied room photo and keep its camera angle, room structure, doors and windows.",
      "Reuse the existing furniture and decor. Keep their appearance and avoid adding new items.",
      `Requested edit: ${prompt.trim()}`,
    ].join(" "));
    const scale = 1024 / Math.max(size.width, size.height);
    const outputDimension = (pixels) => String(Math.max(256, Math.round(pixels * scale / 16) * 16));
    modelForm.set("width", outputDimension(size.width));
    modelForm.set("height", outputDimension(size.height));

    const multipart = new Response(modelForm);
    try {
      const result = await env.AI.run(MODEL, {
        multipart: {
          body: multipart.body,
          contentType: multipart.headers.get("Content-Type"),
        },
      });
      if (typeof result?.image !== "string" || !result.image) {
        return json({ error: "Image provider returned no image." }, 502);
      }
      return json({ imageBase64: result.image });
    } catch {
      return json({ error: "Image generation failed. Check Workers AI usage and try again." }, 502);
    }
  },
};
