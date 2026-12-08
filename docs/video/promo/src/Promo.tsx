import React from 'react';
import {
  AbsoluteFill, Audio, Img, OffthreadVideo, Sequence, interpolate, spring,
  staticFile, useCurrentFrame, useVideoConfig,
} from 'remotion';
import { Lang, TEXT, clipSrc } from './texts';

const PRIMARY = '#5C5EDD';
const INK = '#17262A';
const GOLD = '#FFD36B';
const FONT = "'Nunito', 'Avenir Next', 'Helvetica Neue', Arial, sans-serif";

const useIn = (delay = 0) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  return spring({ frame: frame - delay, fps, config: { damping: 16, stiffness: 120 } });
};

/** Texto grande con entrada suave. */
const Caption: React.FC<{ text: string; sub?: string; color?: string }> = ({ text, sub, color = '#fff' }) => {
  const p = useIn(4);
  return (
    <div style={{ textAlign: 'center', padding: '0 70px', opacity: p, transform: `translateY(${(1 - p) * 40}px)` }}>
      <div style={{ fontFamily: FONT, fontWeight: 800, fontSize: 76, lineHeight: 1.08, color }}>{text}</div>
      {sub && <div style={{ fontFamily: FONT, fontWeight: 600, fontSize: 42, marginTop: 18, color, opacity: 0.85 }}>{sub}</div>}
    </div>
  );
};

/** Marco de teléfono con sombra. */
const Phone: React.FC<{ children: React.ReactNode; scale?: number; y?: number }> = ({ children, scale = 1, y = 0 }) => (
  <div style={{
    width: 700, height: 1244, borderRadius: 64, overflow: 'hidden', background: '#000',
    border: '14px solid #0F1621', boxShadow: '0 40px 90px rgba(10,12,60,0.45)',
    transform: `translateY(${y}px) scale(${scale})`, position: 'relative',
  }}>{children}</div>
);

const shot = (name: string) => (
  <Img src={staticFile(name)} style={{ width: '100%', height: '100%', objectFit: 'cover' }} />
);

const Tally: React.FC = () => {
  const frame = useCurrentFrame();
  const draw = (start: number) => interpolate(frame, [start, start + 10], [0, 1], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });
  const h = 190;
  return (
    <svg width={420} height={260} viewBox="0 0 420 260">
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
  const t = TEXT[lang];
  const p = useIn(0);
  return (
    <AbsoluteFill style={{ background: `linear-gradient(160deg, #738AE6, ${PRIMARY} 70%)`, justifyContent: 'center', alignItems: 'center', gap: 60 }}>
      <Tally />
      <div style={{ opacity: p, transform: `translateY(${(1 - p) * 30}px)` }}>
        <Caption text={t.introTitle} sub={t.introSub} />
      </div>
    </AbsoluteFill>
  );
};

const Scene: React.FC<{ bg: string; caption: string; sub?: string; children: React.ReactNode; dark?: boolean }> =
  ({ bg, caption, sub, children, dark }) => {
    const p = useIn(0);
    return (
      <AbsoluteFill style={{ background: bg, alignItems: 'center' }}>
        <div style={{ marginTop: 130, height: 260 }}>
          <Caption text={caption} sub={sub} color={dark ? INK : '#fff'} />
        </div>
        <div style={{ marginTop: 40, opacity: p, transform: `translateY(${(1 - p) * 120}px)` }}>{children}</div>
      </AbsoluteFill>
    );
  };

const Outro: React.FC<{ lang: Lang }> = ({ lang }) => {
  const t = TEXT[lang];
  const p = useIn(0);
  const b = useIn(14);
  return (
    <AbsoluteFill style={{ background: `linear-gradient(160deg, #738AE6, ${PRIMARY} 70%)`, justifyContent: 'center', alignItems: 'center', gap: 36 }}>
      <Img src={staticFile('icon.png')} style={{ width: 300, height: 300, borderRadius: 70, transform: `scale(${0.6 + 0.4 * p})`, opacity: p, boxShadow: '0 30px 70px rgba(10,12,60,.4)' }} />
      <div style={{ fontFamily: FONT, fontWeight: 800, fontSize: 130, color: '#fff', opacity: p }}>Rayita</div>
      <div style={{ fontFamily: FONT, fontWeight: 600, fontSize: 46, color: '#fff', opacity: p * 0.9 }}>{t.outroSub}</div>
      <div style={{
        marginTop: 50, background: '#fff', color: PRIMARY, fontFamily: FONT, fontWeight: 800, fontSize: 50,
        padding: '30px 64px', borderRadius: 100, opacity: b, transform: `translateY(${(1 - b) * 40}px)`,
      }}>{t.outroCta}</div>
    </AbsoluteFill>
  );
};

const Views = () => {
  const a = useIn(6);
  const b = useIn(16);
  const wrap = (x: number, rot: number, p: number, name: string) => (
    <div style={{ position: 'absolute', left: x, top: 40, opacity: p, transform: `translateY(${(1 - p) * 140}px) rotate(${rot}deg)` }}>
      <div style={{ width: 520, height: 924, borderRadius: 52, overflow: 'hidden', background: '#000', border: '12px solid #0F1621', boxShadow: '0 40px 90px rgba(10,12,60,0.45)' }}>{shot(name)}</div>
    </div>
  );
  return (
    <Scene bg="#F2F3F8" dark caption="Elige cómo verlos" sub="tarjetas, anchas o en lista">
      <div style={{ position: 'relative', width: 1080, height: 1000 }}>
        {wrap(50, -5, a, '05-vista-ancha.png')}
        {wrap(490, 5, b, '06-vista-lista.png')}
      </div>
    </Scene>
  );
};

const Clip: React.FC<{ src: string; from: number; rate?: number }> = ({ src, from, rate = 1 }) => (
  <OffthreadVideo src={staticFile(src)} startFrom={Math.round(from * 30)} playbackRate={rate}
    style={{ width: '100%', height: '100%', objectFit: 'cover' }} muted />
);

export const Promo: React.FC<{ lang?: Lang }> = ({ lang = 'es' }) => {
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
      <Scene bg={`linear-gradient(160deg, #738AE6, ${PRIMARY})`} caption={t.calTitle} sub={t.calSub}>
        <Phone><Clip src={c('12-calendario.mp4')} from={4.5} rate={1.15} /></Phone>
      </Scene>
    </Sequence>
    <Sequence from={400} durationInFrames={190}>
      <Scene bg="#F2F3F8" dark caption={t.createTitle} sub={t.createSub}>
        <Phone><Clip src={c('13-crear.mp4')} from={2.0} rate={2} /></Phone>
      </Scene>
    </Sequence>
    <Sequence from={590} durationInFrames={185}>
      <Scene bg={`linear-gradient(160deg, #738AE6, ${PRIMARY})`} caption={t.viewsTitle} sub={t.viewsSub}>
        <Phone><Clip src={c('11-vistas.mp4')} from={1.0} rate={1.25} /></Phone>
      </Scene>
    </Sequence>
    <Sequence from={775} durationInFrames={90}><Outro lang={lang} /></Sequence>
  </AbsoluteFill>
  );
};
