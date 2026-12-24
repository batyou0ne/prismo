// Short-lived effects over the board. Each one runs on a single animated value and removes itself.
import { memo, useEffect, useMemo, useRef } from 'react';
import { Animated, Easing, StyleSheet, View } from 'react-native';
import type { Color } from '../engine/board.ts';
import { GEM, NATIVE, T } from '../theme.ts';
import { Txt, gemImage } from './kit.tsx';

export interface Popup { text: string; color: string; size: number }
export interface Burst { id: number; cells: { index: number; color: Color }[]; strong: boolean; popups: Popup[]; at: { x: number; y: number } }

const LIFE = 1200;
export const BurstView = memo(function BurstView({ burst, cell, symbols, calm, onDone }: { burst: Burst; cell: number; symbols: boolean; calm: boolean; onDone: (id: number) => void }) {
  const a = useRef(new Animated.Value(0)).current;
  useEffect(() => {
    const run = Animated.timing(a, { toValue: 1, duration: LIFE, easing: Easing.linear, useNativeDriver: NATIVE });
    run.start(({ finished }) => { if (finished) onDone(burst.id); });
    return () => run.stop();
  }, [a, burst.id, onDone]);

  const shards = useMemo(() => {
    if (calm) return [];
    const per = Math.min(burst.strong ? 5 : 3, Math.ceil(56 / Math.max(1, burst.cells.length)));
    return burst.cells.flatMap(({ index, color }) => Array.from({ length: per }, () => {
      const angle = Math.random() * Math.PI * 2, v = 60 + Math.random() * 150, vx = Math.cos(angle) * v, vy = Math.sin(angle) * v - 90;
      const steps = [0, 0.15, 0.3, 0.45, 0.6];
      return {
        color, size: cell * (0.16 + Math.random() * 0.16), left: ((index & 7) + 0.5) * cell, top: ((index >> 3) + 0.5) * cell,
        move: [
          { translateX: a.interpolate({ inputRange: [0, 0.6], outputRange: [0, vx], extrapolate: 'clamp' }) },
          { translateY: a.interpolate({ inputRange: steps, outputRange: steps.map((s) => { const k = s / 0.6; return vy * k + 330 * k * k; }), extrapolate: 'clamp' }) },
          { rotate: a.interpolate({ inputRange: [0, 1], outputRange: ['0deg', `${Math.round((Math.random() - 0.5) * 900)}deg`] }) },
        ],
      };
    }));
  }, [a, burst, calm, cell]);
  const fade = a.interpolate({ inputRange: [0, 0.35, 0.6], outputRange: [1, 0.9, 0], extrapolate: 'clamp' });

  return (
    <View style={[StyleSheet.absoluteFill, { pointerEvents: 'none' }]}>
      {burst.cells.map(({ index, color }) => {
        // The clear sweeps outwards from the piece that caused it.
        const d = Math.min(0.16, Math.hypot(((index & 7) + 0.5) * cell - burst.at.x, ((index >> 3) + 0.5) * cell - burst.at.y) / cell * 0.022);
        return (
          <Animated.Image key={index} source={gemImage(color, symbols)} style={{
            position: 'absolute', left: (index & 7) * cell, top: (index >> 3) * cell, width: cell, height: cell,
            opacity: a.interpolate({ inputRange: [d, d + 0.16], outputRange: [1, 0], extrapolate: 'clamp' }),
            transform: [{ scale: a.interpolate({ inputRange: [d, d + 0.05, d + 0.16], outputRange: [1, calm ? 1 : 1.16, calm ? 1 : 0.4], extrapolate: 'clamp' }) }],
          }} />
        );
      })}
      {shards.map((s, i) => (
        <Animated.View key={i} style={{
          position: 'absolute', left: s.left, top: s.top, width: s.size, height: s.size * 0.7, borderRadius: s.size * 0.2,
          backgroundColor: GEM[s.color], borderWidth: 0.8, borderColor: 'rgba(255,255,255,0.6)', opacity: fade, transform: s.move,
        }} />
      ))}
      <Animated.View style={{
        position: 'absolute', left: Math.max(cell * 1.6, Math.min(cell * 6.4, burst.at.x)) - cell * 4, width: cell * 8, top: Math.max(cell * 1.5, burst.at.y - cell), alignItems: 'center',
        opacity: a.interpolate({ inputRange: [0, 0.08, 0.72, 1], outputRange: [0, 1, 1, 0] }),
        transform: [{ translateY: a.interpolate({ inputRange: [0, 0.3, 1], outputRange: [0, 0, calm ? 0 : -34] }) }, { scale: a.interpolate({ inputRange: [0, 0.12, 0.22, 1], outputRange: [calm ? 1 : 0.5, calm ? 1 : 1.15, 1, 1] }) }],
      }}>
        {burst.popups.map((p) => (
          <Txt key={p.text} style={[T.title, { fontSize: p.size, lineHeight: p.size * 1.2, color: p.color, textShadowColor: 'rgba(10,5,30,0.9)', textShadowRadius: 8, textShadowOffset: { width: 0, height: 2 } }]}>{p.text}</Txt>
        ))}
      </Animated.View>
    </View>
  );
});
