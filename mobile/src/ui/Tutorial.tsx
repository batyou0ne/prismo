// Three short steps on a prepared board: clear a line, make a Harmony, pick a power.
import { useState } from 'react';
import { View } from 'react-native';
import { emptyBoard, type Cell } from '../engine/board.ts';
import * as E from '../engine/engine.ts';
import { shapeIndex } from '../engine/shapes.ts';
import { t } from '../i18n.ts';
import type { Settings } from '../storage.ts';
import { C, T } from '../theme.ts';
import { Game } from './Game.tsx';
import { Button, Card, Rainbow, Txt, st } from './kit.tsx';

function stepState(step: 0 | 1): E.State {
  const b = emptyBoard(), put = (r: number, cells: Cell[]) => cells.forEach((c, i) => { b[r * 8 + i] = c; });
  if (step === 0) { put(7, [4, 4, 2, 0, 0, 0, 5, 1]); put(6, [0, 4, 0, 0, 0, 0, 5, 0]); }
  else { put(7, [3, 3, 3, 3, 0, 0, 2, 5]); put(6, [1, 0, 3, 0, 0, 0, 0, 5]); }
  const piece: E.Piece = { id: 900 + step, shape: shapeIndex(step === 0 ? 'Bar3' : 'Bar2'), color: step === 0 ? 1 : 3 };
  return { ...E.newGame(11), board: b, tray: [null, piece, null], meter: step === 0 ? 20 : 70 };
}

export function Tutorial({ settings, calm, blocked, onPause, onDone }: { settings: Settings; calm: boolean; blocked: boolean; onPause: () => void; onDone: () => void }) {
  const [step, setStep] = useState<0 | 1 | 2 | 3>(0);
  const [state, setState] = useState(() => stepState(0));
  return (
    <View style={{ flex: 1 }}>
      <Game state={state} settings={settings} calm={calm} blocked={blocked || step === 3} onPause={onPause} mustClear={step < 2} note={t.tut[step]}
        onState={(n, out) => {
          setState(n);
          if (step === 0 && out) setTimeout(() => { setState(stepState(1)); setStep(1); }, 1100);
          if (step === 1 && out) setStep(2);
          if (step === 2 && n.held) setTimeout(() => setStep(3), 500);
        }} />
      {step === 3 && (
        <Card>
          <Rainbow text={t.tut[3]} size={30} />
          <Txt style={[T.body, st.center, { color: C.dim, lineHeight: 23 }]}>{t.tutEnd}</Txt>
          <Button primary title={t.letsGo} onPress={onDone} />
        </Card>
      )}
    </View>
  );
}
