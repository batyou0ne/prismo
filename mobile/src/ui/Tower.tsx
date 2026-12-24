// The tower: lens picks between floors, the floor being played, and the end of a climb.
import { useEffect, useState } from 'react';
import { Pressable, ScrollView, View } from 'react-native';
import * as E from '../engine/engine.ts';
import * as W from '../engine/tower.ts';
import { buzz, play } from '../feel.ts';
import { num, t } from '../i18n.ts';
import type { Save } from '../storage.ts';
import { C, GEM, T } from '../theme.ts';
import { Game } from './Game.tsx';
import { Button, Card, Icon, Rainbow, Row, Txt, st, type IconName } from './kit.tsx';

const LENS: Record<W.Lens, [IconName, string]> = {
  spark: ['creation', GEM[1]], amber: ['circle-multiple', GEM[2]], patience: ['timer-sand', GEM[3]], twin: ['content-copy', '#b689f0'],
  breath: ['weather-windy', GEM[4]], sand: ['circle-medium', GEM[2]], quick: ['flash', GEM[4]], seed: ['sprout', GEM[3]],
  mirror: ['mirror', GEM[4]], heart: ['heart', GEM[1]], rainbow: ['looks', GEM[1]], wildfire: ['fire', GEM[1]],
  crystal: ['diamond-stone', GEM[4]], heavy: ['weight-kilogram', '#b689f0'], golden: ['crown', GEM[2]], shield: ['shield', GEM[3]],
};
const LensChip = ({ lens }: { lens: W.Lens }) => (
  <Row style={{ gap: 4, paddingHorizontal: 8, height: 24, borderRadius: 12, borderWidth: 1, borderColor: LENS[lens][1], backgroundColor: 'rgba(255,255,255,0.07)' }}>
    <Icon name={LENS[lens][0]} size={13} color={LENS[lens][1]} /><Txt style={[T.small, { color: LENS[lens][1] }]}>{t.lens[lens][0]}</Txt>
  </Row>
);
export interface Summary { run: W.Run; reward: W.Reward }
interface Cleared { floor: W.FloorPlan; score: number; page: number | null }

export function Tower({ save, patch, calm, blocked, summary, setSummary, onPause, onHome }: {
  save: Save; patch: (f: (s: Save) => Partial<Save>) => void; calm: boolean; blocked: boolean;
  summary: Summary | null; setSummary: (s: Summary | null) => void; onPause: () => void; onHome: () => void;
}) {
  const { run, progress } = save;
  const [cleared, setCleared] = useState<Cleared | null>(null);
  const s = run?.state, ended = !!s && run?.phase === 'playing' && (s.over || E.floorOver(s));

  // Also settles a floor that ended just before the app was closed.
  useEffect(() => {
    if (!ended || !run?.state) return;
    const id = setTimeout(() => {
      const floor = W.FLOORS[run.floor], score = run.state!.score, next = W.finishFloor(run), won = next.phase !== 'lost';
      play(won ? 'best' : 'over'); buzz(won ? 'big' : 'over');
      if (won) setCleared({ floor, score, page: floor.warden && W.wardensBeaten(next) > progress.pages ? W.wardensBeaten(next) - 1 : null });
      if (next.phase === 'won' || next.phase === 'lost') {
        const r = W.record(progress, next);
        setSummary({ run: next, reward: r.reward }); patch(() => ({ run: null, progress: r.progress }));
      } else patch(() => ({ run: next }));
    }, 1000);
    return () => clearTimeout(id);
  }, [ended, run, progress, patch, setSummary]);

  const start = () => { setSummary(null); setCleared(null); patch((v) => ({ run: W.newRun(Math.floor(Math.random() * 2 ** 32), W.unlocked(v.progress)) })); };
  const plan = run ? W.FLOORS[run.floor] : null;

  return (
    <View style={{ flex: 1 }}>
      {run && s && plan && (
        <Game key={run.floor} state={s} settings={save.settings} calm={calm} blocked={blocked} onPause={onPause} stripHeight={56}
          strip={<Strip run={run} />} note={plan.warden ? t.warden[plan.warden][1] : undefined}
          onState={(n) => patch((v) => (v.run ? { run: { ...v.run, state: n } } : {}))} />
      )}

      {cleared ? (
        <Card>
          <Rainbow text={cleared.floor.warden ? t.wardenDown : t.cleared(cleared.floor.number)} size={27} />
          <Txt style={[T.huge, st.center]}>{num(cleared.score)}</Txt>
          <Txt style={[T.label, st.center, { color: C.dim }]}>{t.target} {num(cleared.floor.target)}</Txt>
          {cleared.page !== null && (
            <View style={{ padding: 14, gap: 6, borderRadius: 14, backgroundColor: C.fill }}>
              <Txt style={[T.small, { color: C.accent }]}>{t.page(cleared.page + 1)}</Txt>
              <Txt style={[T.label, { lineHeight: 21 }]}>{t.journal[cleared.page]}</Txt>
            </View>
          )}
          <Button primary title={summary ? t.seeClimb : t.climbOn} onPress={() => setCleared(null)} />
        </Card>
      ) : summary ? (
        <Card>
          <Rainbow text={summary.run.phase === 'won' ? t.won : t.lost} size={26} />
          <Row style={{ justifyContent: 'space-around' }}>
            {[[`${summary.run.cleared}/12`, t.floors], [num(W.totalScore(summary.run)), t.points], [String(summary.run.lenses.length), t.lenses]].map(([v, l]) => (
              <View key={l} style={{ alignItems: 'center' }}><Txt style={T.title}>{v}</Txt><Txt style={[T.small, { color: C.dim }]}>{l}</Txt></View>
            ))}
          </Row>
          {(summary.reward.bestFloor || summary.reward.bestTotal) && <Txt style={[T.body, st.center, { color: C.accent }]}>{summary.reward.bestFloor ? t.highest : t.bestClimb}</Txt>}
          {summary.reward.lenses.length > 0 && <>
            <Txt style={[T.label, st.center, { color: C.dim }]}>{t.unlockedLens}</Txt>
            {summary.reward.lenses.map((l) => <LensRow key={l} lens={l} />)}
          </>}
          <Button primary title={t.newClimb} onPress={start} />
          <Button title={t.home} onPress={onHome} />
        </Card>
      ) : run?.phase === 'lens' && plan ? (
        <Card>
          <Rainbow text={run.floor === 0 ? t.tower : plan.warden ? t.warden[plan.warden][0] : t.floor(plan.number)} size={27} />
          {run.floor === 0 && progress.runs === 0 && <Txt style={[T.label, st.center, { color: C.dim, lineHeight: 20 }]}>{t.story}</Txt>}
          <Txt style={[T.body, st.center]}>{run.floor === 0 ? `${t.floor(1)}: ` : ''}{t.goal(plan.target, plan.limit)}</Txt>
          {plan.warden && <Txt style={[T.label, st.center, { color: C.accent }]}>{t.warden[plan.warden][1]}</Txt>}
          <Txt style={[T.label, st.center, { color: C.dim }]}>{run.floor === 0 ? t.takeFirst : t.take}</Txt>
          {run.options.map((l) => (
            <Pressable key={l} accessibilityRole="button" accessibilityLabel={`${t.lens[l][0]}. ${t.lens[l][1]}`} style={({ pressed }) => pressed && { opacity: 0.7 }}
              onPress={() => { play('power'); buzz('big'); patch((v) => { const n = v.run && W.chooseLens(v.run, l); return n ? { run: n } : {}; }); }}>
              <LensRow lens={l} />
            </Pressable>
          ))}
          <Button title={t.home} onPress={onHome} />
        </Card>
      ) : null}
    </View>
  );
}

const LensRow = ({ lens }: { lens: W.Lens }) => (
  <Row style={{ gap: 12, padding: 12, borderRadius: 16, borderWidth: 1, borderColor: LENS[lens][1], backgroundColor: C.fill }}>
    <View style={{ width: 40, height: 40, borderRadius: 20, alignItems: 'center', justifyContent: 'center', backgroundColor: LENS[lens][1] }}><Icon name={LENS[lens][0]} size={22} color={C.ink} /></View>
    <View style={{ flex: 1 }}><Txt style={T.head}>{t.lens[lens][0]}</Txt><Txt style={[T.label, { color: C.dim }]}>{t.lens[lens][1]}</Txt></View>
  </Row>
);

function Strip({ run }: { run: W.Run }) {
  return (
    <View style={{ gap: 5 }} accessible accessibilityLabel={`${t.floorOf(run.floor + 1)}. ${run.lenses.map((l) => t.lens[l][0]).join(', ')}`}>
      <Row style={{ height: 22, gap: 5 }}>
        {W.FLOORS.map((f, i) => {
          const color = i < run.cleared ? C.accent : i === run.floor ? C.text : 'rgba(255,255,255,0.3)';
          return f.warden ? <Icon key={i} name="shield-half-full" size={i === run.floor ? 17 : 14} color={color} />
            : <View key={i} style={{ width: i === run.floor ? 11 : 8, height: i === run.floor ? 11 : 8, borderRadius: 6, backgroundColor: color }} />;
        })}
        <Txt numberOfLines={1} style={[T.small, { flex: 1, textAlign: 'right', color: C.dim }]}>{t.acts[W.FLOORS[run.floor].act - 1]}</Txt>
      </Row>
      <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={{ gap: 6 }}>{run.lenses.map((l) => <LensChip key={l} lens={l} />)}</ScrollView>
    </View>
  );
}
