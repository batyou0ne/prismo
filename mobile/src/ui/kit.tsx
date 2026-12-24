// Small shared pieces of the interface.
import MaterialCommunityIcons from '@expo/vector-icons/MaterialCommunityIcons';
import type { ComponentProps, ReactNode } from 'react';
import { useEffect, useRef } from 'react';
import { Animated, Image, Pressable, ScrollView, StyleSheet, Text, View, type StyleProp, type TextProps, type ViewStyle } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import type { Color } from '../engine/board.ts';
import type { Piece } from '../engine/engine.ts';
import { SHAPES } from '../engine/shapes.ts';
import { C, NATIVE, RAINBOW, T } from '../theme.ts';

/** Text that grows with the phone's text size, but not so far that the board no longer fits. */
export const Txt = (p: TextProps) => <Text maxFontSizeMultiplier={1.25} {...p} />;

export type IconName = ComponentProps<typeof MaterialCommunityIcons>['name'];
export const Icon = ({ name, size = 20, color = C.text }: { name: IconName; size?: number; color?: string }) =>
  // Hidden from screen readers: the text or button around it says the same thing.
  <MaterialCommunityIcons name={name} size={size} color={color} accessible={false} accessibilityElementsHidden importantForAccessibility="no" />;

const PLAIN = { 1: require('../../assets/gems/coral.png'), 2: require('../../assets/gems/amber.png'), 3: require('../../assets/gems/mint.png'), 4: require('../../assets/gems/sky.png'), 5: require('../../assets/gems/violet.png') };
const MARKED = { 1: require('../../assets/gems/coral-symbol.png'), 2: require('../../assets/gems/amber-symbol.png'), 3: require('../../assets/gems/mint-symbol.png'), 4: require('../../assets/gems/sky-symbol.png'), 5: require('../../assets/gems/violet-symbol.png') };
export const gemImage = (color: Color, symbols: boolean) => (symbols ? MARKED : PLAIN)[color];

/** A whole piece. `cell` is the size of one cell, gap included. */
export function PieceView({ piece, cell, symbols }: { piece: Pick<Piece, 'shape' | 'color'>; cell: number; symbols: boolean }) {
  const s = SHAPES[piece.shape];
  return (
    <View style={{ width: s.w * cell, height: s.h * cell }}>
      {s.cells.map(([r, c]) => (
        <Image key={`${r}${c}`} source={gemImage(piece.color, symbols)} fadeDuration={0}
          style={{ position: 'absolute', left: c * cell + cell * 0.02, top: r * cell + cell * 0.02, width: cell * 0.96, height: cell * 0.96 }} />
      ))}
    </View>
  );
}

export function Rainbow({ text, size }: { text: string; size: number }) {
  const n = Math.max(1, [...text].length - 1);
  return (
    <Txt accessibilityRole="header" style={[T.title, { fontSize: size, textAlign: 'center' }]}>
      {[...text].map((ch, i) => <Txt key={i} style={{ color: RAINBOW[Math.round((i / n) * (RAINBOW.length - 1))] }}>{ch}</Txt>)}
    </Txt>
  );
}

export function Button({ title, sub, onPress, primary, danger }: { title: string; sub?: string; onPress: () => void; primary?: boolean; danger?: boolean }) {
  return (
    <Pressable accessibilityRole="button" onPress={onPress}
      style={({ pressed }) => [st.button, primary ? st.primary : danger ? st.danger : st.glass, pressed && { opacity: 0.8, transform: [{ scale: 0.97 }] }]}>
      <Txt style={[T.head, { textAlign: 'center' }, primary && { color: C.ink }]}>{title}</Txt>
      {!!sub && <Txt style={[T.small, { color: C.dim, textAlign: 'center' }]}>{sub}</Txt>}
    </Pressable>
  );
}
export function RoundButton({ icon, label, onPress }: { icon: IconName; label: string; onPress: () => void }) {
  return (
    <Pressable accessibilityRole="button" accessibilityLabel={label} onPress={onPress} hitSlop={6} style={({ pressed }) => [st.round, pressed && { opacity: 0.6 }]}>
      <Icon name={icon} size={24} />
    </Pressable>
  );
}

/** Dimmed screen with a card in the middle. Scrolls when a small screen cannot hold it. */
export function Card({ children }: { children: ReactNode }) {
  const inset = useSafeAreaInsets(), a = useRef(new Animated.Value(0)).current;
  useEffect(() => { Animated.timing(a, { toValue: 1, duration: 200, useNativeDriver: NATIVE }).start(); }, [a]);
  return (
    <Animated.View accessibilityViewIsModal style={[StyleSheet.absoluteFill, { backgroundColor: 'rgba(5,4,16,0.72)', opacity: a, zIndex: 50 }]}>
      <ScrollView contentContainerStyle={{ flexGrow: 1, justifyContent: 'center', alignItems: 'center', paddingHorizontal: 20, paddingTop: inset.top + 12, paddingBottom: inset.bottom + 12 }}>
        <View style={st.card}>{children}</View>
      </ScrollView>
    </Animated.View>
  );
}
export function Confirm({ title, text, yes, no, onYes, onNo }: { title: string; text: string; yes: string; no: string; onYes: () => void; onNo: () => void }) {
  return (
    <Card>
      <Txt style={[T.title, st.center]}>{title}</Txt>
      <Txt style={[T.body, st.center, { color: C.dim }]}>{text}</Txt>
      <Button title={no} primary onPress={onNo} />
      <Button title={yes} danger onPress={onYes} />
    </Card>
  );
}
export const Row = ({ children, style }: { children: ReactNode; style?: StyleProp<ViewStyle> }) =>
  <View style={[{ flexDirection: 'row', alignItems: 'center' }, style]}>{children}</View>;

export const st = StyleSheet.create({
  center: { textAlign: 'center' },
  button: { width: '100%', maxWidth: 300, minHeight: 54, borderRadius: 27, paddingHorizontal: 18, paddingVertical: 9, alignItems: 'center', justifyContent: 'center', alignSelf: 'center' },
  primary: { backgroundColor: C.accent },
  glass: { backgroundColor: 'rgba(255,255,255,0.11)', borderWidth: 1, borderColor: C.edge },
  danger: { borderWidth: 1, borderColor: C.danger, backgroundColor: 'rgba(255,107,107,0.14)' },
  round: { width: 48, height: 48, borderRadius: 24, backgroundColor: 'rgba(255,255,255,0.1)', alignItems: 'center', justifyContent: 'center' },
  card: { width: '100%', maxWidth: 380, gap: 14, padding: 22, borderRadius: 28, backgroundColor: C.card, borderWidth: 1, borderColor: C.edge },
});
