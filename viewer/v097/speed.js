// Viewer speeds are km/h, at the precision of the slider. Never round up past a rating.
import RS from './rs.json';
import GG from './gg1.json';
import RX from './vehicle.json';

export const fleet = {rs: RS, gg: GG, rx: RX};

export function boundedSpeed(kmh, vehicle) {
  if (!Number.isFinite(kmh)) return 0;
  return Math.max(0, Math.min(vehicle.maxSpeedKmh, Math.round(kmh * 10) / 10));
}

export function speedScale(slider, legend, vehicle) {
  const max = vehicle.maxSpeedKmh;
  slider.max = max;
  slider.title = '最高速度 ' + max + ' km/h';
  legend.replaceChildren();
  // Anchor the intermediate labels to their actual positions along the track.
  const step = max < 120 ? 25 : 40;
  const ticks = [0];
  for (let v = step; v < max - step / 2; v += step) ticks.push(v);
  ticks.push(max);
  for (const v of ticks) {
    const tick = document.createElement('span');
    tick.textContent = v;
    if (v && v < max) tick.style.left = (v / max * 100) + '%';
    legend.append(tick);
  }
}
