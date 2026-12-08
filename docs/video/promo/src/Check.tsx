import React from 'react';
import { AbsoluteFill, OffthreadVideo, staticFile } from 'remotion';

export const Check: React.FC<{ src: string; times: number[] }> = ({ src, times }) => (
  <AbsoluteFill style={{ flexDirection: 'row', flexWrap: 'wrap', background: '#222' }}>
    {times.map((t) => (
      <div key={t} style={{ width: 360, height: 640, position: 'relative' }}>
        <OffthreadVideo src={staticFile(src)} startFrom={Math.round(t * 30)} style={{ width: 360, height: 640 }} muted />
        <div style={{ position: 'absolute', top: 4, left: 4, color: '#f0f', font: 'bold 28px sans-serif' }}>{t}s</div>
      </div>
    ))}
  </AbsoluteFill>
);
