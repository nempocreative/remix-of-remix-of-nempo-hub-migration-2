// Home Service WhatsApp popup: a cute floating chat bubble that opens a short invitation to call
// the GGS team to the customer's home. The bubble is a smiling mascot; the card reads like a real
// chat message (typing dots first, then the message). The green button opens the shared order form
// (which writes the WhatsApp message), the second link opens the Home Service page.
// Copied into the GGS app by patch-popup-wa-home-service.mjs.
import { useEffect, useRef, useState, type MouseEvent } from 'react';
import { Link, useLocation } from 'wouter';
import { openGgsOrder } from './ggs-order-sheet';

const DISMISS_KEY = 'ggs-hs-wa-popup-dismissed';
const AUTO_OPEN_MS = 2600;
// How long the "typing" dots show before the message appears, so the card feels like a real chat.
const TYPING_MS = 1200;

// WhatsApp glyph (Simple Icons), drawn in the current text colour.
const WA_PATH =
  'M17.472 14.382c-.297-.149-1.758-.867-2.03-.967-.273-.099-.471-.148-.67.15-.197.297-.767.966-.94 1.164-.173.199-.347.223-.644.075-.297-.15-1.255-.463-2.39-1.475-.883-.788-1.48-1.761-1.653-2.059-.173-.297-.018-.458.13-.606.134-.133.298-.347.446-.52.149-.174.198-.298.298-.497.099-.198.05-.371-.025-.52-.075-.149-.669-1.612-.916-2.207-.242-.579-.487-.5-.669-.51-.173-.008-.371-.01-.57-.01-.198 0-.52.074-.792.372-.272.297-1.04 1.016-1.04 2.479 0 1.462 1.065 2.875 1.213 3.074.149.198 2.096 3.2 5.077 4.487.709.306 1.262.489 1.694.625.712.227 1.36.195 1.871.118.571-.085 1.758-.719 2.006-1.413.248-.694.248-1.289.173-1.413-.074-.124-.272-.198-.57-.347m-5.421 7.403h-.004a9.87 9.87 0 01-5.031-1.378l-.361-.214-3.741.982.998-3.648-.235-.374a9.86 9.86 0 01-1.51-5.26c.001-5.45 4.436-9.884 9.888-9.884 2.64 0 5.122 1.03 6.988 2.898a9.825 9.825 0 012.893 6.994c-.003 5.45-4.437 9.884-9.885 9.884m8.413-18.297A11.815 11.815 0 0012.05 0C5.495 0 .16 5.335.157 11.892c0 2.096.547 4.142 1.588 5.945L.057 24l6.305-1.654a11.882 11.882 0 005.683 1.448h.005c6.554 0 11.89-5.335 11.893-11.893a11.82 11.82 0 00-3.48-8.413z';

function WaGlyph({ size = 24 }: { size?: number }) {
  return (
    <svg viewBox="0 0 24 24" width={size} height={size} fill="currentColor" aria-hidden="true" focusable="false">
      <path d={WA_PATH} />
    </svg>
  );
}

// The GGS mascot: a smiling chat bubble with blush cheeks.
function GgsMascot({ size = 34 }: { size?: number }) {
  return (
    <svg viewBox="0 0 48 48" width={size} height={size} aria-hidden="true" focusable="false">
      <path
        d="M24 4c11 0 20 7.4 20 16.5S35 37 24 37c-2.4 0-4.7-.4-6.8-1.2L8 38l2.1-6C7 29.6 4 25.4 4 20.5 4 11.4 13 4 24 4z"
        fill="currentColor"
      />
      <circle cx="17.5" cy="19.5" r="2.7" fill="#fff7fa" />
      <circle cx="30.5" cy="19.5" r="2.7" fill="#fff7fa" />
      <path d="M18 25.5c2.2 2.6 7.8 2.6 10 0" stroke="#fff7fa" strokeWidth="2.4" strokeLinecap="round" fill="none" />
      <circle cx="11.5" cy="24" r="3" fill="#ffd6e6" opacity=".8" />
      <circle cx="36.5" cy="24" r="3" fill="#ffd6e6" opacity=".8" />
    </svg>
  );
}

export function GgsHomeServiceWaPopup() {
  const [open, setOpen] = useState(false);
  const [typed, setTyped] = useState(false);
  const [path] = useLocation();
  const timer = useRef<number | undefined>(undefined);

  useEffect(() => {
    let dismissed = false;
    try {
      dismissed = sessionStorage.getItem(DISMISS_KEY) === '1';
    } catch {
      dismissed = false;
    }
    // Closing the card only folds it back into the bubble; the bubble always stays.
    if (dismissed) return;
    timer.current = window.setTimeout(() => setOpen(true), AUTO_OPEN_MS);
    return () => window.clearTimeout(timer.current);
  }, []);

  // The message is "typed" a moment after the card opens, like a real chat.
  useEffect(() => {
    if (!open) {
      setTyped(false);
      return;
    }
    const done = window.setTimeout(() => setTyped(true), TYPING_MS);
    return () => window.clearTimeout(done);
  }, [open]);

  const dismiss = () => {
    setOpen(false);
    try {
      sessionStorage.setItem(DISMISS_KEY, '1');
    } catch {
      // Private browsing: the card may open again on the next page.
    }
  };

  const book = (event: MouseEvent<HTMLButtonElement>) => {
    event.preventDefault();
    openGgsOrder({
      kind: 'home-service',
      studio: 'wanita',
      chooseStudio: true,
      homeService: true,
      source: 'Pop up WhatsApp Home Service',
    });
    dismiss();
  };

  return (
    <div className="ggs-hs-wa" data-testid="ggs-hs-wa-popup">
      {open ? (
        <div className="ggs-hs-wa__card" role="dialog" aria-label="Penawaran Home Service GGS">
          <div className="ggs-hs-wa__head">
            <span className="ggs-hs-wa__mark" aria-hidden="true">
              <GgsMascot size={34} />
            </span>
            <div className="ggs-hs-wa__who">
              <strong>GGS Beauty 💕</strong>
              <span>
                <i aria-hidden="true" />
                {typed ? 'Online — siap dipanggil ke rumahmu' : 'Sedang mengetik…'}
              </span>
            </div>
            <button type="button" className="ggs-hs-wa__close" onClick={dismiss} aria-label="Tutup penawaran Home Service">
              &times;
            </button>
          </div>
          <div className="ggs-hs-wa__body">
            {typed ? (
              <div className="ggs-hs-wa__thread">
                <p className="ggs-hs-wa__say">
                  Halo bestie! 💇‍♀️✨ Tim GGS Beauty bisa <strong>datang ke rumahmu</strong> — potong rambut,
                  creambath, sampai nail art. Mau dijadwalkan hari ini? 💕
                </p>
                <p className="ggs-hs-wa__time">Baru saja</p>
                <button type="button" className="ggs-hs-wa__cta" onClick={book} data-testid="ggs-hs-wa-book">
                  <WaGlyph size={18} /> Mau! Pesan via WhatsApp
                </button>
                {path !== '/home-service' ? (
                  <Link href="/home-service" className="ggs-hs-wa__link" onClick={dismiss} data-testid="ggs-hs-wa-page">
                    Lihat detail Home Service ✨
                  </Link>
                ) : null}
              </div>
            ) : (
              <p className="ggs-hs-wa__dots" aria-hidden="true">
                <i />
                <i />
                <i />
              </p>
            )}
          </div>
        </div>
      ) : (
        <button
          type="button"
          className="ggs-hs-wa__bubble"
          onClick={() => setOpen(true)}
          aria-label="Buka penawaran Home Service GGS"
          data-testid="ggs-hs-wa-open"
        >
          <span className="ggs-hs-wa__face" aria-hidden="true">
            <svg viewBox="0 0 40 24" width="34" height="20" focusable="false">
              <circle cx="13" cy="10" r="2.6" fill="currentColor" />
              <circle cx="27" cy="10" r="2.6" fill="currentColor" />
              <path d="M13 16c2.4 2.8 11.6 2.8 14 0" stroke="currentColor" strokeWidth="2.4" strokeLinecap="round" fill="none" />
              <circle cx="6.5" cy="14" r="3" fill="#ffd6e6" opacity=".85" />
              <circle cx="33.5" cy="14" r="3" fill="#ffd6e6" opacity=".85" />
            </svg>
          </span>
          <span className="ggs-hs-wa__badge" aria-hidden="true">
            <WaGlyph size={13} />
          </span>
          <span className="ggs-hs-wa__count" aria-hidden="true">
            1
          </span>
        </button>
      )}
    </div>
  );
}
