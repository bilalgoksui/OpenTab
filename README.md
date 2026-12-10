# OpenTab

Free, open-source **Windows-style Alt+Tab** for macOS. Switch **window by window**, not app by app.

Not affiliated with AltTab, Contexts, Witch, or any paid switcher.

## Why

macOS `⌘⇥` hops between **applications**. If Safari has five windows, they all hide behind one icon. Windows `Alt+Tab` shows every window. OpenTab brings that to the Mac with **⌥⇥** (Option+Tab — the same key as Alt on a Mac keyboard).

## Features

- **Option+Tab** cycles windows, like Alt+Tab on Windows
- **Option+Shift+Tab** goes backwards
- Live thumbnails, app icon, window title
- Arrow keys, Enter, click, or just release Option
- Esc cancels
- Minimized windows (optional)
- Current display only (optional)
- Menu bar extra, Launch at Login
- Turkish + English follows macOS language

`⌘⇥` stays the system app switcher. OpenTab does not fight it.

## Install

macOS 14 or later. Works on MacBook Pro (and any Mac).

```bash
git clone https://github.com/bilalgoksui/OpenTab.git
cd OpenTab
./Scripts/build.sh
open dist/OpenTab.app
```

Move `dist/OpenTab.app` into `/Applications` if you want Launch at Login.

First launch from Finder: right-click → **Open**.

## Permissions

1. **Accessibility** — required. Lets OpenTab see windows, swallow Option+Tab, and raise the one you pick.
2. **Screen Recording** — optional. Window previews. Without it you still get icons and titles.

System Settings → Privacy & Security. After granting Accessibility, a relaunch may be needed.

## Use

1. Hold **⌥ Option**, tap **Tab**.
2. Keep tapping Tab (or use arrows) until the window you want is highlighted.
3. Release Option.

## Privacy

Everything stays on your Mac. No account, no network, no telemetry.

## License

MIT. Built so you don’t have to pay for window-by-window switching on a Mac.

---

# OpenTab (Türkçe)

Mac’te **Windows’taki Alt+Tab** gibi, **pencere pencere** geçiş. Ücretsiz, açık kaynak.

AltTab, Contexts, Witch veya başka ücretli uygulamalarla ilgisi yok.

## Neden

macOS `⌘⇥` **uygulama** değiştirir. Safari’de beş pencere varsa hepsi tek ikonun arkasındadır. Windows `Alt+Tab` her pencereyi ayrı gösterir. OpenTab bunu Mac’te **⌥⇥** ile yapar (Option tuşu, Mac klavyedeki Alt).

## Özellikler

- **Option+Tab** pencereler arasında dolaşır
- **Option+Shift+Tab** geri gider
- Küçük önizleme, uygulama ikonu, pencere başlığı
- Ok tuşları, Enter, tıklama, veya Option’ı bırakma
- Esc iptal
- Küçültülmüş pencereler (isteğe bağlı)
- Sadece bu ekran (isteğe bağlı)
- Menü çubuğu, açılışta başlat
- macOS dili Türkçe ise arayüz Türkçe

`⌘⇥` sistemin uygulama değiştiricisi olarak kalır.

## Kurulum

macOS 14+.

```bash
git clone https://github.com/bilalgoksui/OpenTab.git
cd OpenTab
./Scripts/build.sh
open dist/OpenTab.app
```

Açılışta başlatmak için uygulamayı `/Applications` klasörüne taşı.

İlk açılışta sağ tık → **Aç**.

## İzinler

1. **Erişilebilirlik** — zorunlu. Option+Tab ve pencereyi öne alma.
2. **Ekran kaydı** — isteğe bağlı. Pencere önizlemeleri.

Sistem Ayarları → Gizlilik ve Güvenlik. Erişilebilirlik izninden sonra uygulamayı yeniden açman gerekebilir.

## Kullanım

1. **⌥ Option** basılı tut, **Tab**’e bas.
2. İstediğin pencere seçilene kadar Tab’e basmaya devam et.
3. Option’ı bırak.

## Lisans

MIT.
