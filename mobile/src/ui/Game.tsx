// One board: dragging, powers and the way moves feel. The parent owns the state and decides what an ending means.
import { memo, useCallback, useEffect, useMemo, useRef, useState, type ReactNode } from 'react';
import { Animated, Easing, Image, PanResponder, Pressable, StyleSheet, View, type GestureResponderEvent } from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { SIZE, canPlace, cellsAt, isRow, type Board, type Color, type Line } from '../engine/board.ts';
import * as E from '../engine/engine.ts';
import { SHAPES, canTurn } from '../engine/shapes.ts';
import { buzz, play } from '../feel.ts';
import { dec, num, t } from '../i18n.ts';
import type { Settings } from '../storage.ts';
import { C, GEM, NATIVE, RAINBOW, T } from '../theme.ts';
import { BurstView, type Burst, type Popup } from './effects.tsx';
import { Icon, PieceView, RoundButton, Row, Txt, gemImage, type IconName } from './kit.tsx';

export const POWER_ICON: Record<E.Power, IconName> = { turn: 'rotate-right', recast: 'shuffle-variant', flare: 'white-balance-sunny' };
type Lit = { line: Line; harmony: boolean };
interface Spot { row: number; col: number }

interface Props {
  state: E.State;
  onState: (s: E.State, out?: E.Outcome) => void;
  settings: Settings;
  calm: boolean;
  /** No input while a card covers the board. */
  blocked: boolean;
  onPause: () => void;
  /** Daily target, shown in the header. */
  target?: number;
  strip?: ReactNode;
  stripHeight?: number;
  /** Shown under the board when nothing more urgent is. */
  note?: string;
  /** Tutorial: only drops that clear a line are accepted. */
  mustClear?: boolean;
}

export function Game({ state, onState, settings, calm, blocked, onPause, target, strip, stripHeight = 0, note, mustClear }: Props) {
  const inset = useSafeAreaInsets();
  const [size, setSize] = useState<{ w: number; h: number } | null>(null);
  const L = useMemo(() => {
    const { w, h } = size ?? { w: 390, h: 844 };
    const wide = Math.min(w - 20, 560), left = (w - wide) / 2, tray = h < 700 ? 88 : 112, top = inset.top + 4 + stripHeight, bottom = Math.max(inset.bottom, 8) + 6;
    const space = h - top - bottom - 62 - 20 - 48 - 34 - tray;
    const cell = Math.max(20, Math.floor(Math.min((wide - 8) / SIZE, space / SIZE)));
    const extra = Math.max(0, space - cell * SIZE), by = top + 62 + 20 + 48 + extra * 0.3;
    return { w, h, wide, left, tray, top, cell, bx: (w - cell * SIZE) / 2, by, hint: by + cell * SIZE + 10, ty: h - bottom - tray - extra * 0.3, slot: wide / 4 };
  }, [size, inset.top, inset.bottom, stripHeight]);

  const [drag, setDrag] = useState<{ src: E.Source; piece: E.Piece } | null>(null);
  const [spot, setSpot] = useState<{ at: Spot | null; keep: boolean; lit: Lit[] }>({ at: null, keep: false, lit: [] });
  const [armed, setArmed] = useState(false);
  const [aim, setAim] = useState<Spot | null>(null);
  const [bursts, setBursts] = useState<Burst[]>([]);
  const [fresh, setFresh] = useState<number[]>([]);
  const [picking, setPicking] = useState(false);
  const pos = useRef(new Animated.ValueXY()).current, lift = useRef(new Animated.Value(0)).current;
  const scale = useRef(new Animated.Value(1)).current, shake = useRef(new Animated.Value(0)).current;
  const burstId = useRef(0);
  const endBurst = useCallback((id: number) => setBursts((b) => b.filter((x) => x.id !== id)), []);

  // The pan responder is created once, so it reads everything through this.
  const now = useRef({ state, L, armed, blocked, settings, calm, mustClear, onState });
  now.current = { state, L, armed, blocked, settings, calm, mustClear, onState };
  const commit = (s: E.State, out?: E.Outcome) => { now.current.state = s; now.current.onState(s, out); };

  // Let the clear play out before the power pick slides in.
  useEffect(() => {
    if (!state.choosing) { setPicking(false); return; }
    const id = setTimeout(() => { setPicking(true); play('power'); buzz('big'); }, 750);
    return () => clearTimeout(id);
  }, [state.choosing]);
  useEffect(() => { setArmed(false); setAim(null); }, [state.held]);

  const slotCenter = (src: E.Source) => { const { L: l } = now.current; return { x: l.left + l.slot * ((src === 'keep' ? 3 : src) + 0.5), y: l.ty + l.tray / 2 }; };
  const trayCell = (p: E.Piece) => {
    const { L: l } = now.current, s = SHAPES[p.shape];
    return Math.min(l.cell * 0.6, (l.slot - 14) / s.w, (l.tray - 14) / s.h);
  };

  function showOutcome(out: E.Outcome, center: { x: number; y: number }) {
    const { L: l, calm: still, state: s } = now.current;
    buzz('place'); setFresh(out.placed);
    if (!out.lines.length) play('place');
    else {
      buzz(out.harmony.length ? 'big' : 'clear');
      play(out.harmony.length ? 'harmony' : out.lines.length > 1 ? 'multi' : 'clear');
      if (out.lines.length >= 3 && !still) {
        shake.setValue(0);
        Animated.sequence([7, -6, 4, 0].map((toValue) => Animated.timing(shake, { toValue, duration: 60, useNativeDriver: NATIVE }))).start();
      }
    }
    const pop: Popup[] = [];
    if (out.lines.length) pop.push({ text: `+${num(out.points)}`, color: C.text, size: 32 });
    if (out.perfect) pop.push({ text: t.perfect, color: C.accent, size: 34 });
    if (out.pure.length) pop.push({ text: t.pure + (1 + s.rules.pureExtra), color: RAINBOW[4], size: 25 });
    else if (out.harmony.length) pop.push({ text: t.harmony + (1 + s.rules.harmonyExtra), color: C.accent, size: 24 });
    if (out.lines.length && out.streakMultiplier > 1) pop.push({ text: t.streak + dec(out.streakMultiplier), color: C.sky, size: 20 });
    if (out.extraPieces) pop.push({ text: t.pieces(out.extraPieces), color: C.good, size: 20 });
    if (out.rescued) pop.push({ text: t.shield, color: C.good, size: 26 });
    if (out.newBest) { pop.push({ text: t.newBest, color: C.accent, size: 22 }); play('best'); }
    if (pop.length) addBurst({ cells: out.cleared, strong: out.harmony.length > 0, popups: pop, at: { x: center.x - l.bx, y: center.y - l.by } });
  }
  const addBurst = (b: Omit<Burst, 'id'>) => setBursts((all) => [...all.slice(-3), { ...b, id: ++burstId.current }]);

  function usePowerButton() {
    const { state: s, blocked: no } = now.current;
    if (no || s.over || s.choosing || E.floorOver(s) || !s.held) return;
    if (s.held === 'recast') { const n = E.recast(s); if (n) { play('power'); buzz('big'); commit(n); } return; }
    buzz('snap'); setArmed((a) => !a);
  }
  function pick(p: E.Power) {
    const n = E.choosePower(now.current.state, p);
    if (n) { play('power'); buzz('big'); commit(n); }
  }

  const pan = useMemo(() => {
    let touch: { id: number | string; kind: 'drag' | 'turn' | 'flare'; src?: E.Source; piece?: E.Piece; x: number; y: number; far: boolean; at: Spot | null; keep: boolean } | null = null;

    /** Where the floating piece's top-left corner sits: above the finger, so the thumb never hides it. */
    const liftFor = (p: E.Piece) => now.current.L.cell * 1.5 + (SHAPES[p.shape].h * now.current.L.cell) / 2;
    const snap = (p: E.Piece, x: number, y: number): Spot | null => {
      const { L: l, state: s } = now.current, sh = SHAPES[p.shape];
      const fc = (x - (sh.w * l.cell) / 2 - l.bx) / l.cell, fr = (y - liftFor(p) - (sh.h * l.cell) / 2 - l.by) / l.cell;
      let best: Spot | null = null, near = 0.8;
      for (let dr = -1; dr <= 1; dr++) for (let dc = -1; dc <= 1; dc++) {
        const row = Math.round(fr) + dr, col = Math.round(fc) + dc, d = Math.hypot(row - fr, col - fc);
        if (d < near && canPlace(s.board, p.shape, row, col)) { best = { row, col }; near = d; }
      }
      return best;
    };
    const cellAt = (x: number, y: number): Spot | null => {
      const { L: l } = now.current, row = Math.floor((y - l.by) / l.cell), col = Math.floor((x - l.bx) / l.cell);
      return row >= 0 && col >= 0 && row < SIZE && col < SIZE ? { row, col } : null;
    };
    const slotAt = (x: number, y: number): E.Source | null => {
      const { L: l } = now.current, i = Math.floor((x - l.left) / l.slot);
      return y < l.ty - 12 || i < 0 || i > 3 ? null : i === 3 ? 'keep' : (i as E.Source);
    };
    const point = (e: GestureResponderEvent) => {
      const all = e.nativeEvent.touches ?? [], same = all.find((a) => String(a.identifier) === String(touch?.id));
      const p = same ?? e.nativeEvent; return { x: p.pageX, y: p.pageY };
    };
    const goBack = (src: E.Source, p: E.Piece) => {
      const c = slotCenter(src), o = { duration: 190, easing: Easing.out(Easing.cubic), useNativeDriver: NATIVE };
      Animated.parallel([
        Animated.timing(pos, { toValue: c, ...o }), Animated.timing(lift, { toValue: 0, ...o }),
        Animated.timing(scale, { toValue: trayCell(p) / now.current.L.cell, ...o }),
      ]).start(({ finished }) => { if (finished) setDrag(null); });
    };
    const clearSpot = () => setSpot({ at: null, keep: false, lit: [] });

    const start = (e: GestureResponderEvent) => {
      const { state: s, armed: on, blocked: no, L: l } = now.current;
      touch = null;
      if (no || s.over || s.choosing || E.floorOver(s)) return;
      const { pageX: x, pageY: y, identifier: id } = e.nativeEvent;
      if (on && s.held === 'flare') {
        const at = cellAt(x, y);
        if (at) { touch = { id, kind: 'flare', x, y, far: false, at, keep: false }; setAim(at); }
        return;
      }
      const src = slotAt(x, y), piece = src === null ? null : E.pieceAt(s, src);
      if (src === null || !piece) return;
      if (on && s.held === 'turn') { touch = { id, kind: 'turn', src, x, y, far: false, at: null, keep: false }; return; }
      touch = { id, kind: 'drag', src, piece, x, y, far: false, at: null, keep: false };
      pos.stopAnimation(); lift.stopAnimation(); scale.stopAnimation();
      pos.setValue({ x, y }); lift.setValue(0); scale.setValue(trayCell(piece) / l.cell);
      setDrag({ src, piece }); clearSpot();
      buzz('pickup'); play('pickup');
      Animated.parallel([
        Animated.timing(lift, { toValue: -liftFor(piece), duration: 110, easing: Easing.out(Easing.cubic), useNativeDriver: NATIVE }),
        Animated.timing(scale, { toValue: 1, duration: 110, easing: Easing.out(Easing.cubic), useNativeDriver: NATIVE }),
      ]).start();
    };
    const move = (e: GestureResponderEvent) => {
      if (!touch) return;
      const { x, y } = point(e);
      if (Math.hypot(x - touch.x, y - touch.y) > 10) touch.far = true;
      if (touch.kind === 'flare') {
        const at = cellAt(x, y);
        if (at?.row !== touch.at?.row || at?.col !== touch.at?.col) { touch.at = at; setAim(at); buzz('snap'); }
        return;
      }
      if (touch.kind !== 'drag' || !touch.piece) return;
      pos.setValue({ x, y });
      const { state: s } = now.current;
      const keep = touch.src !== 'keep' && !s.keep && !s.floor?.keepLocked && slotAt(x, y) === 'keep';
      const at = keep || !touch.far ? null : snap(touch.piece, x, y);
      if (at?.row === touch.at?.row && at?.col === touch.at?.col && keep === touch.keep) return;
      touch.at = at; touch.keep = keep;
      setSpot({ at, keep, lit: at ? E.preview(s, touch.src!, at.row, at.col) : [] });
      if (at || keep) buzz('snap');
    };
    const end = (e: GestureResponderEvent) => {
      // A quick flick can lift off before the last move arrives, so take the release point too.
      move(e);
      const k = touch; touch = null;
      if (!k) return;
      const { state: s, L: l } = now.current;
      if (k.kind === 'flare') {
        setAim(null);
        const n = k.at && E.flare(s, k.at.row, k.at.col);
        if (!n || !k.at) { if (k.at) buzz('refuse'); return; }
        const at = { x: (k.at.col + 0.5) * l.cell, y: (k.at.row + 0.5) * l.cell };
        addBurst({ cells: E.flareCells(s, k.at.row, k.at.col), strong: true, popups: [], at });
        play('multi'); buzz('big'); commit(n);
        return;
      }
      const turn = () => {
        const n = E.turnPiece(now.current.state, k.src!);
        if (n) { play('pickup'); buzz('snap'); commit(n); } else buzz('refuse');
      };
      if (k.kind === 'turn') { turn(); return; }
      clearSpot();
      if (!k.far && s.turning === k.piece!.id) { setDrag(null); turn(); return; }
      if (k.keep) {
        const n = E.keepPiece(s, k.src!);
        if (n) { setDrag(null); play('place'); buzz('place'); commit(n); return; }
      }
      const r = k.at && !(now.current.mustClear && !E.preview(s, k.src!, k.at.row, k.at.col).length) ? E.place(s, k.src!, k.at.row, k.at.col) : null;
      if (!r || !k.at) { if (k.far) buzz('refuse'); goBack(k.src!, k.piece!); return; }
      const sh = SHAPES[k.piece!.shape];
      setDrag(null); commit(r.state, r.out);
      showOutcome(r.out, { x: l.bx + (k.at.col + sh.w / 2) * l.cell, y: l.by + (k.at.row + sh.h / 2) * l.cell });
    };
    return PanResponder.create({
      onStartShouldSetPanResponder: () => true,
      onMoveShouldSetPanResponder: () => false,
      onPanResponderTerminationRequest: () => false,
      onPanResponderGrant: start,
      onPanResponderMove: move,
      onPanResponderRelease: end,
      // The system took the touch away (a call, a gesture): put everything back.
      onPanResponderTerminate: () => { const k = touch; touch = null; setAim(null); clearSpot(); if (k?.piece) goBack(k.src!, k.piece); },
    });
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const fits = useMemo(() => new Set(E.piecesOf(state).filter((p) => SHAPES[p.shape] && fitsBoard(state.board, p.shape)).map((p) => p.id)), [state.board, state.tray, state.keep]);
  const power = state.held, floor = state.floor, stuckWithPower = !state.over && !state.choosing && !!power && fits.size === 0;
  const hint = armed && power === 'turn' ? t.turnHint : armed && power === 'flare' ? t.flareHint
    : state.turning !== null ? t.turnMore : stuckWithPower && power ? t.stuck(t.power[power][0]) : null;
  const slotOf = (src: E.Source) => {
    const p = E.pieceAt(state, src), mine = drag?.src === src;
    const turnable = !!p && canTurn(p.shape) && ((armed && power === 'turn') || state.turning === p.id);
    return (
      <View key={src} style={{ width: L.slot, height: L.tray, alignItems: 'center', justifyContent: 'center', opacity: !p || fits.has(p.id) || turnable ? 1 : 0.4 }}>
        {turnable && <View style={[gs.dash, { inset: 3, borderColor: C.accent }]} />}
        {p && !mine && <Pop key={`${p.id}-${p.shape}`} calm={calm}><PieceView piece={p} cell={trayCell(p)} symbols={settings.symbols} /></Pop>}
      </View>
    );
  };

  return (
    <View style={{ flex: 1 }} onLayout={(e) => { const { width: w, height: h } = e.nativeEvent.layout; if (w && h) setSize({ w, h }); }}>
      {size && <>
        {!!strip && <View style={{ position: 'absolute', top: inset.top + 4, left: L.left, width: L.wide, height: stripHeight }}>{strip}</View>}

        <Row style={{ position: 'absolute', top: L.top, left: L.left, width: L.wide, height: 62, justifyContent: 'space-between' }}>
          <View style={{ width: '29%' }}>
            {floor ? (
              <View accessible accessibilityLabel={`${t.target} ${floor.target}, ${Math.max(0, floor.limit - floor.used)} ${t.piecesLeft}`}>
                <Stat icon="flag-variant" text={num(floor.target)} color={C.accent} />
                <Stat icon="layers-triple" text={String(Math.max(0, floor.limit - floor.used))} color={floor.limit - floor.used <= 3 ? C.danger : C.text} />
              </View>
            ) : (
              <View>
                {target !== undefined && <Stat icon={state.score >= target ? 'check-decagram' : 'flag-variant'} text={num(target)} color={state.score >= target ? C.good : C.accent} />}
                <Stat icon="crown" text={num(state.best)} color={target === undefined ? C.accent : C.dim} />
              </View>
            )}
          </View>
          <Txt accessibilityLabel={`${state.score} ${t.points}`} numberOfLines={1} adjustsFontSizeToFit style={[T.huge, { flex: 1, fontSize: 44, textAlign: 'center' }]}>{num(state.score)}</Txt>
          <View style={{ width: '29%', alignItems: 'flex-end' }}><RoundButton icon="pause" label={t.pause} onPress={onPause} /></View>
        </Row>
        <Txt style={[T.label, { position: 'absolute', top: L.top + 60, left: 0, right: 0, height: 20, textAlign: 'center', color: C.sky }]}>
          {state.streak > 1 ? t.streak + dec(E.streakMultiplier(state.rules, state.streak)) : ''}
        </Txt>

        <Row style={{ position: 'absolute', top: L.top + 82, left: L.left, width: L.wide, height: 48, gap: 12, zIndex: 5 }}>
          <Meter value={state.meter / state.rules.meterMax} width={L.wide - 60} calm={calm} />
          <PowerButton power={power} armed={armed} urgent={stuckWithPower && !armed} calm={calm} onPress={usePowerButton} />
        </Row>

        <Animated.View style={[gs.board, { left: L.bx - 4, top: L.by - 4, width: L.cell * SIZE + 8, height: L.cell * SIZE + 8, transform: [{ translateX: shake }] }, armed && power === 'flare' && { borderColor: C.accent, borderWidth: 2 }]}>
          <View style={{ position: 'absolute', left: 3, top: 3, width: L.cell * SIZE, height: L.cell * SIZE }}>
            <Cells board={state.board} cell={L.cell} fresh={fresh} symbols={settings.symbols} calm={calm} />
            {drag && spot.at && <Ghost piece={drag.piece} at={spot.at} lit={spot.lit} cell={L.cell} symbols={settings.symbols} />}
            {aim && <View style={{ position: 'absolute', left: Math.max(0, aim.col - 1) * L.cell, top: Math.max(0, aim.row - 1) * L.cell,
              width: (Math.min(7, aim.col + 1) - Math.max(0, aim.col - 1) + 1) * L.cell, height: (Math.min(7, aim.row + 1) - Math.max(0, aim.row - 1) + 1) * L.cell,
              borderRadius: 10, borderWidth: 3, borderColor: C.accent, backgroundColor: 'rgba(255,200,87,0.28)' }} />}
            {bursts.map((b) => <BurstView key={b.id} burst={b} cell={L.cell} symbols={settings.symbols} calm={calm} onDone={endBurst} />)}
          </View>
        </Animated.View>

        <Txt accessibilityLiveRegion="polite" numberOfLines={2} style={[T.label, { position: 'absolute', top: L.hint, left: L.left, width: L.wide, textAlign: 'center', color: hint ? C.accent : C.dim, fontSize: hint ? 15 : 13.5 }]}>
          {picking ? t.pickPower : hint ?? note ?? ''}
        </Txt>

        <Row style={{ position: 'absolute', left: L.left, top: L.ty, width: L.wide, height: L.tray }}>
          {([0, 1, 2] as const).map(slotOf)}
          <View style={{ width: L.slot, height: L.tray }}>
            <View style={[gs.dash, { inset: 4, borderColor: spot.keep ? C.accent : C.edge, backgroundColor: spot.keep ? 'rgba(255,200,87,0.18)' : 'rgba(255,255,255,0.05)' }]} />
            {!state.keep && (
              <View style={[StyleSheet.absoluteFill, { alignItems: 'center', justifyContent: 'center', gap: 2, opacity: floor?.keepLocked ? 0.5 : 0.8 }]}>
                <Icon name={floor?.keepLocked ? 'lock' : 'tray-arrow-down'} size={22} />
                <Txt style={T.small}>{floor?.keepLocked ? t.sealed : t.keep}</Txt>
              </View>
            )}
            {slotOf('keep')}
          </View>
        </Row>

        {/* Catches every touch on the board and tray. */}
        <View {...pan.panHandlers} collapsable={false} style={[{ position: 'absolute', left: 0, right: 0, top: L.by - 6, bottom: 0 }, gs.touch]} />

        {drag && (
          <Animated.View style={{
            position: 'absolute', left: (-SHAPES[drag.piece.shape].w * L.cell) / 2, top: (-SHAPES[drag.piece.shape].h * L.cell) / 2, pointerEvents: 'none', zIndex: 10,
            transform: [{ translateX: pos.x }, { translateY: pos.y }, { translateY: lift }, { scale }],
          }}><PieceView piece={drag.piece} cell={L.cell} symbols={settings.symbols} /></Animated.View>
        )}

        {picking && (
          <View style={[gs.picker, { left: L.left, width: L.wide, bottom: Math.min(L.h - L.ty - L.tray - 4, Math.max(inset.bottom, 8)), minHeight: L.tray + 8 }]}>
            {E.POWERS.map((p) => (
              <Pressable key={p} accessibilityRole="button" accessibilityLabel={`${t.power[p][0]}. ${t.power[p][1]}`} onPress={() => pick(p)} style={({ pressed }) => [gs.power, pressed && { opacity: 0.7 }]}>
                <Icon name={POWER_ICON[p]} size={26} color={C.accent} />
                <Txt style={T.body}>{t.power[p][0]}</Txt>
                <Txt style={[T.small, { color: C.dim, textAlign: 'center' }]}>{t.power[p][1]}</Txt>
              </Pressable>
            ))}
          </View>
        )}
      </>}
    </View>
  );
}

function fitsBoard(b: Board, shape: number): boolean {
  for (let r = 0; r < SIZE; r++) for (let c = 0; c < SIZE; c++) if (canPlace(b, shape, r, c)) return true;
  return false;
}
const Stat = ({ icon, text, color }: { icon: IconName; text: string; color: string }) => (
  <Row style={{ gap: 5 }}><Icon name={icon} size={18} color={color} /><Txt numberOfLines={1} style={[T.head, { fontSize: 17, color }]}>{text}</Txt></Row>
);

function Pop({ children, calm }: { children: ReactNode; calm: boolean }) {
  const a = useRef(new Animated.Value(calm ? 1 : 0.5)).current;
  useEffect(() => { Animated.spring(a, { toValue: 1, speed: 22, bounciness: 7, useNativeDriver: NATIVE }).start(); }, [a]);
  return <Animated.View style={{ transform: [{ scale: a }] }}>{children}</Animated.View>;
}

const CellView = memo(function CellView({ index, color, cell, fresh, symbols }: { index: number; color: Color; cell: number; fresh: boolean; symbols: boolean }) {
  const a = useRef(new Animated.Value(fresh ? 1.14 : 1)).current;
  useEffect(() => { if (fresh) Animated.spring(a, { toValue: 1, speed: 24, bounciness: 8, useNativeDriver: NATIVE }).start(); }, [a, fresh]);
  return <Animated.Image source={gemImage(color, symbols)} fadeDuration={0} style={{ position: 'absolute', left: ((index & 7) + 0.02) * cell, top: ((index >> 3) + 0.02) * cell, width: cell * 0.96, height: cell * 0.96, transform: [{ scale: a }] }} />;
});
const Cells = memo(function Cells({ board, cell, fresh, symbols, calm }: { board: Board; cell: number; fresh: number[]; symbols: boolean; calm: boolean }) {
  const lines = [1, 2, 3, 4, 5, 6, 7];
  return (
    <>
      {lines.map((i) => <View key={`h${i}`} style={{ position: 'absolute', left: 0, right: 0, top: i * cell - 0.5, height: 1, backgroundColor: C.line }} />)}
      {lines.map((i) => <View key={`v${i}`} style={{ position: 'absolute', top: 0, bottom: 0, left: i * cell - 0.5, width: 1, backgroundColor: C.line }} />)}
      {board.map((c, i) => (c ? <CellView key={`${i}-${c}`} index={i} color={c} cell={cell} fresh={!calm && fresh.includes(i)} symbols={symbols} /> : null))}
    </>
  );
});
function Ghost({ piece, at, lit, cell, symbols }: { piece: E.Piece; at: Spot; lit: Lit[]; cell: number; symbols: boolean }) {
  return (
    <>
      {lit.map(({ line, harmony }) => (
        <View key={line} style={{
          position: 'absolute', borderRadius: cell * 0.22, borderWidth: harmony ? 3 : 2, borderColor: harmony ? C.accent : GEM[piece.color],
          backgroundColor: harmony ? 'rgba(255,200,87,0.30)' : 'rgba(255,255,255,0.16)', zIndex: 3,
          ...(isRow(line) ? { left: 0, top: line * cell, width: cell * SIZE, height: cell } : { left: (line - SIZE) * cell, top: 0, width: cell, height: cell * SIZE }),
        }} />
      ))}
      {cellsAt(piece.shape, at.row, at.col).map((i) => (
        <Image key={i} source={gemImage(piece.color, symbols)} fadeDuration={0} style={{ position: 'absolute', left: (i & 7) * cell, top: (i >> 3) * cell, width: cell, height: cell, opacity: 0.45 }} />
      ))}
    </>
  );
}

function Meter({ value, width, calm }: { value: number; width: number; calm: boolean }) {
  const a = useRef(new Animated.Value(value)).current;
  useEffect(() => { Animated.timing(a, { toValue: value, duration: calm ? 0 : 420, easing: Easing.out(Easing.cubic), useNativeDriver: NATIVE }).start(); }, [a, value, calm]);
  return (
    <View accessible accessibilityRole="progressbar" accessibilityLabel={t.meter} accessibilityValue={{ min: 0, max: 100, now: Math.round(value * 100) }}
      style={{ width, height: 14, borderRadius: 7, overflow: 'hidden', backgroundColor: 'rgba(255,255,255,0.12)' }}>
      <Animated.View style={{ width, height: 14, borderRadius: 7, overflow: 'hidden', transform: [{ translateX: a.interpolate({ inputRange: [0, 1], outputRange: [-width, 0] }) }] }}>
        {/* Moves the other way, so the colors stay in place while the bar grows. */}
        <Animated.Image source={require('../../assets/rainbow.png')} fadeDuration={0} resizeMode="stretch"
          style={{ width, height: 14, transform: [{ translateX: a.interpolate({ inputRange: [0, 1], outputRange: [width, 0] }) }] }} />
      </Animated.View>
    </View>
  );
}
function PowerButton({ power, armed, urgent, calm, onPress }: { power: E.Power | null; armed: boolean; urgent: boolean; calm: boolean; onPress: () => void }) {
  const a = useRef(new Animated.Value(1)).current;
  useEffect(() => {
    if (!urgent || calm) { a.setValue(1); return; }
    const loop = Animated.loop(Animated.sequence([1.18, 1].map((toValue) => Animated.timing(a, { toValue, duration: 420, useNativeDriver: NATIVE }))));
    loop.start(); return () => loop.stop();
  }, [a, urgent, calm]);
  return (
    <Animated.View style={{ transform: [{ scale: a }] }}>
      <Pressable disabled={!power} hitSlop={8} accessibilityRole="button" accessibilityState={{ disabled: !power, selected: armed }} accessibilityLabel={power ? `${t.use} ${t.power[power][0]}` : t.meter} onPress={onPress}
        style={[gs.powerButton, power ? { backgroundColor: C.accent } : null, armed && { borderColor: C.text }]}>
        <Icon name={power ? POWER_ICON[power] : 'creation'} size={24} color={power ? C.ink : 'rgba(255,255,255,0.4)'} />
      </Pressable>
    </Animated.View>
  );
}

const gs = StyleSheet.create({
  board: { position: 'absolute', borderRadius: 14, borderWidth: 1, borderColor: C.edge, backgroundColor: 'rgba(20,14,46,0.55)' },
  dash: { position: 'absolute', borderRadius: 14, borderWidth: 1.5, borderStyle: 'dashed' },
  touch: { userSelect: 'none', touchAction: 'none' } as object,
  picker: { position: 'absolute', zIndex: 20, flexDirection: 'row', gap: 8, padding: 8, borderRadius: 20, backgroundColor: C.card, borderWidth: 1, borderColor: C.accent },
  power: { flex: 1, alignItems: 'center', justifyContent: 'center', gap: 2, borderRadius: 14, padding: 6, backgroundColor: 'rgba(255,255,255,0.1)' },
  powerButton: { width: 48, height: 48, borderRadius: 24, borderWidth: 2, borderColor: 'transparent', alignItems: 'center', justifyContent: 'center', backgroundColor: 'rgba(255,255,255,0.08)' },
});
