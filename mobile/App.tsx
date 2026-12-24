import MaterialCommunityIcons from '@expo/vector-icons/MaterialCommunityIcons';
import Constants from 'expo-constants';
import { useFonts } from 'expo-font';
import * as SplashScreen from 'expo-splash-screen';
import { StatusBar } from 'expo-status-bar';
import { useCallback, useEffect, useRef, useState } from 'react';
import { AccessibilityInfo, BackHandler, Image, ScrollView, StyleSheet, Switch, View } from 'react-native';
import { SafeAreaProvider, useSafeAreaInsets } from 'react-native-safe-area-context';
import * as E from './src/engine/engine.ts';
import * as W from './src/engine/tower.ts';
import { buzz, play, setFeel } from './src/feel.ts';
import { num, t } from './src/i18n.ts';
import { liveStreak, loadSave, today, writeSave, type Save, type Settings } from './src/storage.ts';
import { C, T } from './src/theme.ts';
import { Game } from './src/ui/Game.tsx';
import { Tower, type Summary } from './src/ui/Tower.tsx';
import { Tutorial } from './src/ui/Tutorial.tsx';
import { Button, Card, Confirm, Icon, Rainbow, RoundButton, Row, Txt, gemImage, st, type IconName } from './src/ui/kit.tsx';

SplashScreen.preventAutoHideAsync().catch(() => {});
type Screen = 'home' | 'endless' | 'daily' | 'tower' | 'tutorial';
type Sheet = 'pause' | 'settings' | 'help' | 'sureNew' | 'sureQuit';

export default function App() {
  const [fonts, fontError] = useFonts({
    Black: require('@expo-google-fonts/nunito/900Black/Nunito_900Black.ttf'),
    Heavy: require('@expo-google-fonts/nunito/800ExtraBold/Nunito_800ExtraBold.ttf'),
    Bold: require('@expo-google-fonts/nunito/700Bold/Nunito_700Bold.ttf'),
    ...MaterialCommunityIcons.font,
  });
  const [save, setSave] = useState<Save | null>(null);
  useEffect(() => { loadSave().then(setSave); }, []);
  const ready = (fonts || !!fontError) && !!save;
  useEffect(() => { if (ready) SplashScreen.hideAsync().catch(() => {}); }, [ready]);
  return (
    <SafeAreaProvider>
      <StatusBar style="light" />
      <View style={{ flex: 1, backgroundColor: C.night }}>
        <Image source={require('./assets/background.png')} fadeDuration={0} resizeMode="cover" style={[StyleSheet.absoluteFill, { width: '100%', height: '100%' }]} />
        {ready && save && <Main first={save} />}
      </View>
    </SafeAreaProvider>
  );
}

const newSeed = () => Math.floor(Math.random() * 2 ** 32);

function Main({ first }: { first: Save }) {
  const [save, setSave] = useState(first);
  const latest = useRef(first);
  const patch = useCallback((f: (s: Save) => Partial<Save>) => {
    latest.current = { ...latest.current, ...f(latest.current) };
    setSave(latest.current); writeSave(latest.current);
  }, []);

  const [screen, setScreen] = useState<Screen>('home');
  // Sheets stack: Settings opened from Pause returns to Pause.
  const [sheets, setSheets] = useState<Sheet[]>([]);
  const sheet = sheets.at(-1) ?? null;
  const open = (s: Sheet) => setSheets((a) => [...a, s]), close = () => setSheets((a) => a.slice(0, -1));
  const [day, setDay] = useState(today);
  const [ended, setEnded] = useState<{ score: number; best: number } | null>(null);
  const [summary, setSummary] = useState<Summary | null>(null);
  const [afterTutorial, setAfterTutorial] = useState<Screen>('home');

  const [systemCalm, setSystemCalm] = useState(false);
  useEffect(() => {
    AccessibilityInfo.isReduceMotionEnabled().then(setSystemCalm).catch(() => {});
    const sub = AccessibilityInfo.addEventListener('reduceMotionChanged', setSystemCalm);
    return () => sub.remove();
  }, []);
  const calm = save.settings.reduceMotion || systemCalm;
  useEffect(() => setFeel(save.settings), [save.settings]);

  const goHome = useCallback(() => { setSheets([]); setEnded(null); setSummary(null); setDay(today()); setScreen('home'); }, []);
  // Android's back button or gesture.
  useEffect(() => {
    const sub = BackHandler.addEventListener('hardwareBackPress', () => {
      if (sheets.length) close();
      else if (screen === 'home') return false;
      else if (ended || summary) goHome();
      else open('pause');
      return true;
    });
    return () => sub.remove();
  }, [sheets.length, screen, ended, summary, goHome]);

  // MARK: Starting games
  const startEndless = (fresh: boolean) => {
    if (fresh || !save.endless || save.endless.over) patch((s) => ({ endless: E.newGame(newSeed(), { best: s.best }) }));
    setEnded(null); setSheets([]); setScreen('endless');
  };
  const startDaily = (fresh: boolean) => {
    const d = fresh ? day : today();
    setDay(d);
    const best = save.daily?.id === d.id ? save.daily.best : 0, going = !fresh && save.daily?.id === d.id ? save.daily.state : null;
    if (!going || going.over) patch(() => ({ daily: { id: d.id, best, state: E.newDaily(d, best) } }));
    setEnded(null); setSheets([]); setScreen('daily');
  };
  const startTower = () => {
    if (!save.run) patch((s) => ({ run: W.newRun(newSeed(), W.unlocked(s.progress)) }));
    setSummary(null); setSheets([]); setScreen('tower');
  };
  const openTutorial = (then: Screen) => { setAfterTutorial(then); setSheets([]); setScreen('tutorial'); };
  const endTutorial = () => { patch(() => ({ tutorialDone: true })); if (afterTutorial === 'endless') startEndless(!save.endless); else goHome(); };

  // MARK: Playing
  const live = screen === 'endless' ? save.endless : screen === 'daily' ? save.daily?.state ?? null : null;
  const onState = (n: E.State) => {
    if (screen === 'endless') patch((s) => ({ endless: n, best: Math.max(s.best, n.score) }));
    if (screen === 'daily') patch((s) => {
      const won = n.score >= day.target && s.lastDailyWin !== day.id;
      const [y, m, d] = day.id.split('-').map(Number), before = new Date(y, m - 1, d - 1);
      const yesterday = E.dailyFor(before.getFullYear(), before.getMonth() + 1, before.getDate()).id;
      if (won) { play('best'); buzz('big'); }
      return {
        daily: { id: day.id, best: Math.max(s.daily?.best ?? 0, n.score), state: n },
        ...(won ? { lastDailyWin: day.id, dailyStreak: s.lastDailyWin === yesterday ? s.dailyStreak + 1 : 1 } : {}),
      };
    });
  };
  const over = !!live?.over;
  useEffect(() => {
    if (!over || !live) return;
    const id = setTimeout(() => {
      play('over'); buzz('over'); setEnded({ score: live.score, best: live.best });
    }, 1000);
    return () => clearTimeout(id);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [over]);
  /** A finished game is dropped, so Home does not offer to continue it. */
  const leaveEnded = () => {
    if (screen === 'endless') patch(() => ({ endless: null }));
    if (screen === 'daily') patch((s) => ({ daily: s.daily && { ...s.daily, state: null } }));
    goHome();
  };
  const quitRun = () => {
    const { run, progress } = latest.current;
    setSheets([]);
    if (!run) return;
    const lost = W.abandon(run), r = W.record(progress, lost);
    patch(() => ({ run: null, progress: r.progress })); setSummary({ run: lost, reward: r.reward });
  };
  const setting = (k: keyof Settings) => (v: boolean) => patch((s) => ({ settings: { ...s.settings, [k]: v } }));
  const common = { settings: save.settings, calm, blocked: !!sheet || !!ended, onPause: () => open('pause') };

  return (
    <View style={{ flex: 1 }}>
      {screen === 'home' && (
        <Home save={save} onHelp={() => open('help')} onSettings={() => open('settings')} onDaily={() => startDaily(false)} onTower={startTower}
          onPlay={() => (save.tutorialDone || save.endless ? startEndless(false) : openTutorial('endless'))} onNew={() => open('sureNew')} />
      )}
      {live && <Game key={screen + String(live.fixedSeed)} {...common} state={live} onState={onState} target={screen === 'daily' ? day.target : undefined} />}
      {screen === 'tower' && <Tower save={save} patch={patch} calm={calm} blocked={!!sheet} summary={summary} setSummary={setSummary} onPause={() => open('pause')} onHome={goHome} />}
      {screen === 'tutorial' && <Tutorial {...common} onDone={endTutorial} />}

      {ended && (
        <Card>
          <Txt style={[T.head, st.center, { color: C.dim }]}>{t.over}</Txt>
          <Txt style={[T.huge, st.center, { fontSize: 62 }]}>{num(ended.score)}</Txt>
          <Txt style={[T.head, st.center, { color: C.accent }]}>{ended.score > 0 && ended.score === ended.best ? t.newBest : `${t.best} ${num(ended.best)}`}</Txt>
          {screen === 'daily' && <Txt style={[T.body, st.center, { color: ended.score >= day.target ? C.good : C.dim }]}>{ended.score >= day.target ? t.targetReached : `${t.dailyTarget} ${num(day.target)}`}</Txt>}
          <Button primary title={t.again} onPress={() => (screen === 'daily' ? startDaily(true) : startEndless(true))} />
          <Button title={t.home} onPress={leaveEnded} />
        </Card>
      )}

      {sheet === 'pause' && (
        <Card>
          <Txt style={[T.title, st.center]}>{t.paused}</Txt>
          <Button primary title={t.goOn} onPress={close} />
          {screen === 'tutorial' ? <Button title={t.skip} onPress={endTutorial} />
            : screen === 'tower' ? <Button title={t.giveUp} onPress={() => open('sureQuit')} /> : <Button title={t.restart} onPress={() => open('sureNew')} />}
          <Button title={t.settings} onPress={() => open('settings')} />
          <Button title={t.home} onPress={goHome} />
        </Card>
      )}
      {sheet === 'sureNew' && <Confirm title={t.sureNew} text={t.sureNewText} yes={t.yesNew} no={t.cancel} onNo={close} onYes={() => (screen === 'daily' ? startDaily(true) : startEndless(true))} />}
      {sheet === 'sureQuit' && <Confirm title={t.sureQuit} text={t.sureQuitText} yes={t.yesQuit} no={t.cancel} onNo={close} onYes={quitRun} />}
      {sheet === 'settings' && (
        <Card>
          <Txt style={[T.title, st.center]}>{t.settings}</Txt>
          {([['sound', t.sound], ['haptics', t.haptics], ['symbols', t.symbols, t.symbolsText], ['reduceMotion', t.reduceMotion]] as [keyof Settings, string, string?][]).map(([k, label, sub]) => (
            <Row key={k} style={{ justifyContent: 'space-between', minHeight: 48, gap: 12 }}>
              <View style={{ flex: 1 }}><Txt style={T.body}>{label}</Txt>{!!sub && <Txt style={[T.small, { color: C.dim }]}>{sub}</Txt>}</View>
              <Switch accessibilityLabel={label} value={save.settings[k]} onValueChange={setting(k)} trackColor={{ true: C.accent, false: '#5b5273' }} thumbColor="#ffffff" />
            </Row>
          ))}
          {screen === 'home' && <Button title={t.tutorial} onPress={() => openTutorial('home')} />}
          <Txt style={[T.small, st.center, { color: C.dim }]}>{t.privacy}{'\n'}{t.version} {Constants.expoConfig?.version ?? ''}</Txt>
          <Button primary title={t.done} onPress={close} />
        </Card>
      )}
      {sheet === 'help' && (
        <Card>
          <Txt style={[T.title, st.center]}>{t.help}</Txt>
          {t.rules.map(([icon, title, text]) => (
            <Row key={title} style={{ gap: 12, alignItems: 'flex-start' }}>
              <View style={{ width: 38, height: 38, borderRadius: 19, backgroundColor: C.accent, alignItems: 'center', justifyContent: 'center' }}><Icon name={icon as IconName} color={C.ink} size={21} /></View>
              <View style={{ flex: 1 }}><Txt style={T.body}>{title}</Txt><Txt style={[T.label, { color: C.dim, lineHeight: 19 }]}>{text}</Txt></View>
            </Row>
          ))}
          <Button primary title={t.done} onPress={close} />
        </Card>
      )}
    </View>
  );
}

function Home({ save, onHelp, onSettings, onPlay, onNew, onDaily, onTower }: { save: Save; onHelp: () => void; onSettings: () => void; onPlay: () => void; onNew: () => void; onDaily: () => void; onTower: () => void }) {
  const inset = useSafeAreaInsets(), puzzle = today(), streak = liveStreak(save), going = !!save.endless && !save.endless.over;
  const best = save.daily?.id === puzzle.id ? save.daily.best : 0, { progress, run } = save;
  const daily = [`${t.target} ${num(puzzle.target)}`, best > 0 && `${t.todayBest} ${num(best)}`, streak > 0 && t.streakDays(streak)].filter(Boolean).join(' · ');
  return (
    <ScrollView contentContainerStyle={{ flexGrow: 1, paddingTop: inset.top + 8, paddingBottom: inset.bottom + 20, paddingHorizontal: 16, alignItems: 'center' }}>
      <Row style={{ width: '100%', maxWidth: 560, justifyContent: 'space-between' }}>
        <RoundButton icon="help" label={t.help} onPress={onHelp} />
        <RoundButton icon="cog" label={t.settings} onPress={onSettings} />
      </Row>
      <View style={{ flex: 1, justifyContent: 'center', alignItems: 'center', paddingVertical: 20 }}>
        <Logo symbols={save.settings.symbols} />
        <View style={{ height: 14 }} />
        <Rainbow text="PRISMO" size={56} />
        <Txt style={[T.body, st.center, { color: C.dim }]}>{t.tagline}</Txt>
        {save.best > 0 && <Row style={{ gap: 6, marginTop: 14 }}><Icon name="crown" color={C.accent} /><Txt style={[T.head, { color: C.accent }]}>{t.best} {num(save.best)}</Txt></Row>}
      </View>
      <View style={{ width: '100%', gap: 12 }}>
        <Button primary title={going ? t.resume : t.play} onPress={onPlay} />
        {going && <Button title={t.newGame} onPress={onNew} />}
        <Button title={t.daily} sub={daily} onPress={onDaily} />
        <Button title={run ? t.resumeClimb : t.tower} sub={run ? `${t.tower} · ${t.floorOf(run.floor + 1)}` : progress.runs ? t.towerBest(progress.bestFloor, progress.lenses) : t.towerNew} onPress={onTower} />
      </View>
    </ScrollView>
  );
}
const Logo = ({ symbols }: { symbols: boolean }) => (
  <View accessible={false} style={{ gap: 3, alignItems: 'center' }}>
    {([[5, 4, 3], [2, 1]] as const).map((row, i) => <Row key={i} style={{ gap: 3 }}>{row.map((c) => <Image key={c} source={gemImage(c, symbols)} fadeDuration={0} style={{ width: 46, height: 46 }} />)}</Row>)}
  </View>
);
