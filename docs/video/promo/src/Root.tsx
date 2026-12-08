import { Composition } from 'remotion';
import { Promo } from './Promo';
import { Check } from './Check';
import { PromoWide } from './PromoWide';

export const Root = () => (
  <>
  <Composition id="Check" component={Check} durationInFrames={1} fps={30} width={1080} height={1280} defaultProps={{ src: '12-calendario.mp4', times: [1, 3, 5, 7, 9, 11] }} />
  <Composition id="Promo" component={Promo} durationInFrames={865} fps={30} width={1080} height={1920} defaultProps={{ lang: 'es' }} />
  <Composition id="PromoEn" component={Promo} durationInFrames={865} fps={30} width={1080} height={1920} defaultProps={{ lang: 'en' }} />
  <Composition id="PromoWide" component={PromoWide} durationInFrames={865} fps={30} width={1920} height={1080} defaultProps={{ lang: 'es' }} />
  <Composition id="PromoWideEn" component={PromoWide} durationInFrames={865} fps={30} width={1920} height={1080} defaultProps={{ lang: 'en' }} />
  </>
);
