// LG/Samsung mağaza QA demo hesabı: gerçek bir IPTV aboneliği paylaşmadan test imkânı
// vermek için app/api/import/route.ts'teki sahte Xtream hesabının (server=".../demo",
// kullanıcı="demo", şifre="demo") yayın/film/dizi URL'lerini gerçek, herkese açık
// örnek videolara yönlendirir. Path şekli Xtream'in kendi konvansiyonuyla birebir aynı:
// /demo/{kind}/{username}/{password}/{id}.{ext}
//
// Hedeflerin biçimi, import route'undaki container_extension ile aynı olmalı: TV oynatıcısı
// biçimi URL uzantısından seçer (.ts → mpegts.js, .m3u8 → hls.js, diğer → <video>).
// HLS hedefleri tarayıcıdan (hls.js) okunduğu için CORS'u açık olmalı.
// Not: storage.googleapis.com/gtv-videos-bucket örnekleri artık 403 veriyor; kullanmayın.
const TARGETS: Record<string, Record<string, string>> = {
  live: {
    // Apple'ın bipbop_16x9 örneği Chromium'un yerleşik HLS oynatıcısında açılmıyor; Mux'ın
    // dai-discontinuity-deltatre örneği reklam (Yospace) etiketleri taşıyor. İkisini de kullanmayın:
    // LG formunda uygulama "reklamsız" beyan edildi.
    "1": "https://test-streams.mux.dev/pts_shift/master.m3u8",
    "2": "https://test-streams.mux.dev/test_001/stream.m3u8",
  },
  movie: {
    // Tears of Steel ve Big Buck Bunny: Blender Foundation, CC BY.
    "101": "https://demo.unified-streaming.com/k8s/features/stable/video/tears-of-steel/tears-of-steel.ism/.m3u8",
    "102": "https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8",
  },
  series: {
    // Sintel fragmanı: Blender Foundation, CC BY.
    "301": "https://download.blender.org/durian/trailer/sintel_trailer-480p.mp4",
    "302": "https://devstreaming-cdn.apple.com/videos/streaming/examples/img_bipbop_adv_example_ts/master.m3u8",
  },
};

export async function GET(_request: Request, { params }: { params: Promise<{ path: string[] }> }) {
  const { path } = await params;
  const [kind, username, password, file] = path || [];
  if (username !== "demo" || password !== "demo") return new Response("Not found", { status: 404 });
  const id = (file || "").replace(/\.[^.]+$/, "");
  const target = TARGETS[kind || ""]?.[id];
  if (!target) return new Response("Not found", { status: 404 });
  // hls.js oynatma listesini fetch/XHR ile CORS modunda ister; tarayıcı, zincirdeki her
  // yönlendirme yanıtında da Access-Control-Allow-Origin bekler. Response.redirect başlıkları
  // değiştirilemez (immutable) olduğu için yanıt elle kurulur.
  return new Response(null, {
    status: 302,
    headers: { location: target, "access-control-allow-origin": "*", "cache-control": "no-store" },
  });
}
