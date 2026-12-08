import { Composition } from 'remotion';
import { Promo } from './Promo';
import { Check } from './Check';

export const Root = () => (
  <>
  <Composition id="Check" component={Check} durationInFrames={1} fps={30} width={1080} height={1280} defaultProps={{ src: '12-calendario.mp4', times: [1, 3, 5, 7, 9, 11] }} />
  <Composition id="Promo" component={Promo} durationInFrames={865} fps={30} width={1080} height={1920} />
  </>
);
