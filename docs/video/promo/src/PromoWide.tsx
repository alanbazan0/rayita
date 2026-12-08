import React from 'react';
import {
  AbsoluteFill, Audio, Img, OffthreadVideo, Sequence, interpolate, spring,
  staticFile, useCurrentFrame, useVideoConfig,
} from 'remotion';
import { Lang, TEXT, clipSrc } from './texts';

/** Versión horizontal 16:9 (1920x1080) del promo: mismos clips y música que Promo.tsx. */
const PRIMARY = '#5C5EDD';
const INK = '#17262A';
const GOLD = '#FFD36B';
const FONT = "'Nunito', 'Avenir Next', 'Helvetica Neue', Arial, sans-serif";
const GRADIENT = `linear-gradient(160deg, #738AE6, ${PRIMARY} 70%)`;

const useIn = (delay = 0) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  return spring({ frame: frame - delay, fps, config: { damping: 16, stiffness: 120 } });
};

/** Teléfono de 540x960 (el de Promo.tsx, 700x1244, escalado). */
const PHONE_W = 540;
const PHONE_H = 960;
const PHONE_SCALE = PHONE_H / 1244;

const Phone: React.FC<{ children: React.ReactNode }> = ({ children }) => (
  <div style={{ width: PHONE_W, height: PHONE_H, position: 'relative' }}>
    <div style={{
      width: 700, height: 1244, borderRadius: 64, overflow: 'hidden', background: '#000',
      border: '14px solid #0F1621', boxShadow: '0 40px 90px rgba(10,12,60,0.45)',
      transform: `scale(${PHONE_SCALE})`, transformOrigin: 'top left', position: 'absolute', top: 0, left: 0,
    }}>{children}</div>
  </div>
);

const Clip: React.FC<{ src: string; from: number; rate?: number }> = ({ src, from, rate = 1 }) => (
  <OffthreadVideo src={staticFile(src)} startFrom={Math.round(from * 30)} playbackRate={rate}
    style={{ width: '100%', height: '100%', objectFit: 'cover' }} muted />
);

const Tally: React.FC<{ size?: number }> = ({ size = 1 }) => {
  const frame = useCurrentFrame();
  const draw = (start: number) => interpolate(frame, [start, start + 10], [0, 1], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });
  const h = 190;
  return (
    <svg width={420 * size} height={260 * size} viewBox="0 0 420 260">
      {[0, 1, 2, 3].map((i) => (
        <line key={i} x1={50 + i * 90} y1={30} x2={50 + i * 90} y2={30 + h * draw(8 + i * 8)}
          stroke="#fff" strokeWidth={30} strokeLinecap="round" />
      ))}
      <line x1={20} y1={225} x2={20 + 370 * draw(44)} y2={225 - 190 * draw(44)}
        stroke={GOLD} strokeWidth={30} strokeLinecap="round" />
    </svg>
  );
};

const Intro: React.FC<{ lang: Lang }> = ({ lang }) => {
  const tx = TEXT[lang];
  const p = useIn(0);
  const t = useIn(6);
  return (
    <AbsoluteFill style={{ background: GRADIENT, justifyContent: 'center', alignItems: 'center', flexDirection: 'row', gap: 90 }}>
      <div style={{ opacity: p }}><Tally size={1.5} /></div>
      <div style={{ opacity: t, transform: `translateX(${(1 - t) * 60}px)`, maxWidth: 900 }}>
        <div style={{ fontFamily: FONT, fontWeight: 800, fontSize: 112, lineHeight: 1.05, color: '#fff' }}>{tx.introTitle}</div>
        <div style={{ fontFamily: FONT, fontWeight: 600, fontSize: 52, marginTop: 24, color: '#fff', opacity: 0.88 }}>
          {tx.introSub}
        </div>
      </div>
    </AbsoluteFill>
  );
};

/** Texto a un lado y teléfono al otro; `phoneRight` alterna para dar variedad. */
const Scene: React.FC<{
  bg: string; caption: string; sub: string; phoneRight?: boolean; dark?: boolean; children: React.ReactNode;
}> = ({ bg, caption, sub, phoneRight = true, dark, children }) => {
  const p = useIn(0);
  const t = useIn(4);
  const color = dark ? INK : '#fff';
  const dir = phoneRight ? 1 : -1;
  return (
    <AbsoluteFill style={{ background: bg, flexDirection: phoneRight ? 'row' : 'row-reverse', alignItems: 'center', justifyContent: 'center', gap: 130 }}>
      <div style={{ width: 800, opacity: t, transform: `translateX(${-dir * (1 - t) * 70}px)` }}>
        <div style={{ fontFamily: FONT, fontWeight: 800, fontSize: 104, lineHeight: 1.06, color }}>{caption}</div>
        <div style={{ fontFamily: FONT, fontWeight: 600, fontSize: 50, marginTop: 26, color, opacity: 0.85 }}>{sub}</div>
      </div>
      <div style={{ opacity: p, transform: `translateY(${(1 - p) * 140}px)` }}>{children}</div>
    </AbsoluteFill>
  );
};

const Outro: React.FC<{ lang: Lang }> = ({ lang }) => {
  const tx = TEXT[lang];
  const p = useIn(0);
  const b = useIn(14);
  return (
    <AbsoluteFill style={{ background: GRADIENT, justifyContent: 'center', alignItems: 'center', flexDirection: 'row', gap: 110 }}>
      <Img src={staticFile('icon.png')} style={{ width: 380, height: 380, borderRadius: 88, transform: `scale(${0.6 + 0.4 * p})`, opacity: p, boxShadow: '0 30px 70px rgba(10,12,60,.4)' }} />
      <div>
        <div style={{ fontFamily: FONT, fontWeight: 800, fontSize: 170, color: '#fff', opacity: p, lineHeight: 1 }}>Rayita</div>
        <div style={{ fontFamily: FONT, fontWeight: 600, fontSize: 56, color: '#fff', opacity: p * 0.9, marginTop: 10 }}>{tx.outroSub}</div>
        <div style={{
          marginTop: 50, display: 'inline-block', background: '#fff', color: PRIMARY, fontFamily: FONT, fontWeight: 800, fontSize: 54,
          padding: '28px 62px', borderRadius: 100, opacity: b, transform: `translateY(${(1 - b) * 40}px)`,
        }}>{tx.outroCta}</div>
      </div>
    </AbsoluteFill>
  );
};

export const PromoWide: React.FC<{ lang?: Lang }> = ({ lang = 'es' }) => {
  const t = TEXT[lang];
  const c = (name: string) => clipSrc(lang, name);
  return (
  <AbsoluteFill>
    <Audio src={staticFile('music.wav')} volume={0.8} />
    <Sequence from={0} durationInFrames={90}><Intro lang={lang} /></Sequence>
    <Sequence from={90} durationInFrames={120}>
      <Scene bg="#F2F3F8" dark caption={t.markTitle} sub={t.markSub}>
        <Phone><Clip src={c('02-marcar.mp4')} from={1.5} /></Phone>
      </Scene>
    </Sequence>
    <Sequence from={210} durationInFrames={190}>
      <Scene bg={GRADIENT} phoneRight={false} caption={t.calTitle} sub={t.calSub}>
        <Phone><Clip src={c('12-calendario.mp4')} from={4.5} rate={1.15} /></Phone>
      </Scene>
    </Sequence>
    <Sequence from={400} durationInFrames={190}>
      <Scene bg="#F2F3F8" dark caption={t.createTitle} sub={t.createSub}>
        <Phone><Clip src={c('13-crear.mp4')} from={2.0} rate={2} /></Phone>
      </Scene>
    </Sequence>
    <Sequence from={590} durationInFrames={185}>
      <Scene bg={GRADIENT} phoneRight={false} caption={t.viewsTitle} sub={t.viewsSub}>
        <Phone><Clip src={c('11-vistas.mp4')} from={1.0} rate={1.25} /></Phone>
      </Scene>
    </Sequence>
    <Sequence from={775} durationInFrames={90}><Outro lang={lang} /></Sequence>
  </AbsoluteFill>
  );
};
