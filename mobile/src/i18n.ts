import { getLocales } from 'expo-localization';
import type { Power } from './engine/engine.ts';
import type { Lens, Warden } from './engine/tower.ts';

const en = {
  tagline: 'Line up light. Match the colors.', best: 'Best', play: 'Play', resume: 'Continue', newGame: 'New game',
  daily: 'Daily Prism', target: 'Target', todayBest: "today's best", streakDays: (n: number) => `${n}-day streak`,
  tower: 'Broken Prism Tower', towerNew: '12 floors, 3 Wardens, new every climb', resumeClimb: 'Continue climb',
  towerBest: (f: number, l: number) => `Best ${f}/12 floors · ${l} lenses`, floorOf: (n: number) => `Floor ${n} of 12`,
  sureNew: 'Start a new game?', sureNewText: 'Your current game will be lost.', sureQuit: 'Give up this climb?', sureQuitText: 'The climb ends here. You keep what you unlocked.',
  cancel: 'Cancel', yesNew: 'Start new', yesQuit: 'Give up', home: 'Home', paused: 'Paused', goOn: 'Resume', restart: 'Restart', giveUp: 'Give up climb',
  settings: 'Settings', sound: 'Sound', haptics: 'Haptics', reduceMotion: 'Reduce motion', symbols: 'Symbols on gems', symbolsText: 'Tell colors apart by shape',
  help: 'How to play', tutorial: 'Play the tutorial', done: 'Done', privacy: 'Prismo collects no data. Your games stay on this device.', version: 'Version', back: 'Back',
  over: 'No more moves', again: 'Play again', newBest: 'New best!', targetReached: 'Daily target reached!', dailyTarget: 'Daily target',
  keep: 'KEEP', sealed: 'SEALED', harmony: 'HARMONY ×', pure: 'PURE ×', streak: 'STREAK ×', perfect: 'PERFECT!', shield: 'GLASS SHIELD', pieces: (n: number) => `+${n} PIECE`,
  pickPower: 'Prism charged! Pick a power', stuck: (p: string) => `Nothing fits. Use ${p}!`, turnHint: 'Tap a piece to turn it', turnMore: 'Tap again to keep turning, or drag it',
  flareHint: 'Touch the board, aim, and let go', piecesLeft: 'pieces left', meter: 'Prism meter', pause: 'Pause', use: 'Use',
  power: { turn: ['Turn', 'Rotate one piece'], recast: ['Recast', 'Get 3 new pieces'], flare: ['Flare', 'Clear a 3×3 area'] } as Record<Power, [string, string]>,
  tut: ['Drag the piece into the gap. A full row or column clears.', '6 gems of one color in a line make a Harmony: triple points and a big charge.', 'The meter is full! Pick a power and keep it for a tight spot.', "You're ready"],
  tutEnd: 'Plan for color, keep the board open, and save your power for when nothing fits.', letsGo: "Let's play", skip: 'Skip',
  rules: [
    ['hand-pointing-up', 'Fill lines', 'Drag pieces onto the board. A full row or column clears. New pieces come when all 3 are placed.'],
    ['creation', 'Harmony', 'A line with at least 6 gems of one color scores 3× and charges the Prism meter. All 8 the same: 5×.'],
    ['flash', 'Streaks', 'Clear often to grow your multiplier, up to ×3. Three moves without a clear reset it.'],
    ['white-balance-sunny', 'Powers', 'A full meter lets you pick Turn, Recast or Flare. Hold it until you need it.'],
    ['tray-arrow-down', 'Keep', 'Drag a piece onto Keep to save it for later.'],
    ['calendar-star', 'Daily Prism', 'The same board and the same pieces for everyone, every day. Reach the target to grow your streak.'],
    ['castle', 'Broken Prism Tower', 'Climb 12 floors, each with a score target and a piece limit. Take a lens between floors. Every fourth floor a Warden breaks a rule.'],
  ] as [string, string, string][],
  acts: ['Glass Steps', 'Violet Gallery', 'Reverse Light'],
  story: 'A glass tower rises through the clouds. The Great Prism at its top once lit the world. Now it lies in pieces across twelve floors. You are the Light Cartographer. Climb.',
  takeFirst: 'Take one lens. It bends the rules for the whole climb.', take: 'Vitra the glass merchant holds out three lenses. Take one.',
  floor: (n: number) => `Floor ${n}`, goal: (t: number, l: number) => `Score ${t} in ${l} pieces`,
  cleared: (n: number) => `Floor ${n} cleared`, wardenDown: 'Warden defeated', climbOn: 'Keep climbing', seeClimb: 'See the climb',
  won: 'The Prism is whole', lost: 'The tower threw you down', floors: 'floors', points: 'points', lenses: 'lenses', newClimb: 'New climb',
  highest: 'Highest climb yet', bestClimb: 'Best climb score yet', unlockedLens: 'The tower remembers. New lens:', page: (n: number) => `Journal page ${n} of 3`,
  warden: {
    column: ['The Column Warden', "Rows don't clear here. Only columns count."], violet: ['Heavy Violet', 'Every tray brings a heavy violet piece, and violet lines are never Harmony.'],
    tide: ['Reverse Tide', 'Your pieces turn after every move, and Keep is sealed.'],
  } as Record<Warden, [string, string]>,
  journal: [
    'I beat the first Warden. Between its columns lay a note in handwriting much like my own: “This time, don’t touch the Prism.”',
    'Heavy Violet knew my name. It said the Prism never fell. Someone carried it to the edge of the tower and let go.',
    'At the top the Warden turned, and the face was mine. Tonight I put the pieces back, and the light comes home.',
  ],
  lens: {
    spark: ['Spark', '+25 points for every line you clear.'], amber: ['Amber Lens', '+40 for every cleared line with an amber gem.'],
    patience: ['Patience Stone', 'Your streak survives 5 moves without a clear, not 3.'], twin: ['Twin Light', 'Clear 2 or more lines at once for ×1.3 points.'],
    breath: ['Deep Breath', '+3 pieces on every floor.'], sand: ['Sand Grain', 'Every tray brings a single-cell piece.'],
    quick: ['Quick Prism', 'The Prism meter charges 50% faster.'], seed: ['Light Seed', 'Every floor starts with the meter half full.'],
    mirror: ['Mirror Lens', '5 gems of one color are enough for a Harmony.'], heart: ['Prism Heart', 'Every Harmony line gives one extra piece.'],
    rainbow: ['Rainbow', '+60 for a cleared line with all five colors.'], wildfire: ['Wildfire', 'Streaks grow faster and go up to ×4.'],
    crystal: ['Crystal Clear', 'Emptying the board is worth 3× more.'], heavy: ['Heavy Hand', '+20 for placing a piece of five cells.'],
    golden: ['Golden Ratio', 'Harmony lines score 4×, pure lines 6×.'], shield: ['Glass Shield', 'Once per floor, a tray with no moves is replaced.'],
  } as Record<Lens, [string, string]>,
};

const tr: typeof en = {
  tagline: 'Işığı diz. Renkleri eşleştir.', best: 'Rekor', play: 'Oyna', resume: 'Devam et', newGame: 'Yeni oyun',
  daily: 'Günün Prizması', target: 'Hedef', todayBest: 'bugünkü en iyi', streakDays: (n) => `${n} günlük seri`,
  tower: 'Kırık Prizma Kulesi', towerNew: '12 kat, 3 Bekçi, her tırmanış farklı', resumeClimb: 'Tırmanışa devam et',
  towerBest: (f, l) => `En iyi ${f}/12 kat · ${l} mercek`, floorOf: (n) => `Kat ${n}/12`,
  sureNew: 'Yeni oyuna başla?', sureNewText: 'Süren oyunun silinecek.', sureQuit: 'Tırmanışı bırak?', sureQuitText: 'Tırmanış burada biter. Açtıkların sende kalır.',
  cancel: 'Vazgeç', yesNew: 'Yeni başlat', yesQuit: 'Bırak', home: 'Ana ekran', paused: 'Duraklatıldı', goOn: 'Devam et', restart: 'Baştan başla', giveUp: 'Tırmanışı bırak',
  settings: 'Ayarlar', sound: 'Ses', haptics: 'Titreşim', reduceMotion: 'Hareketi azalt', symbols: 'Taşlarda simge', symbolsText: 'Renkleri şekilden de ayırt et',
  help: 'Nasıl oynanır', tutorial: 'Öğreticiyi oyna', done: 'Tamam', privacy: 'Prismo veri toplamaz. Oyunların bu cihazda kalır.', version: 'Sürüm', back: 'Geri',
  over: 'Hamle kalmadı', again: 'Tekrar oyna', newBest: 'Yeni rekor!', targetReached: 'Günün hedefi tamam!', dailyTarget: 'Günün hedefi',
  keep: 'SAKLA', sealed: 'KİLİTLİ', harmony: 'UYUM ×', pure: 'SAF ×', streak: 'SERİ ×', perfect: 'KUSURSUZ!', shield: 'CAM KALKAN', pieces: (n) => `+${n} PARÇA`,
  pickPower: 'Prizma doldu! Bir güç seç', stuck: (p) => `Hiçbiri sığmıyor. ${p} kullan!`, turnHint: 'Döndürmek için parçaya dokun', turnMore: 'Tekrar dokunup döndür ya da sürükle',
  flareHint: 'Tahtaya dokun, nişan al, bırak', piecesLeft: 'parça kaldı', meter: 'Prizma göstergesi', pause: 'Duraklat', use: 'Kullan:',
  power: { turn: ['Döndür', 'Bir parçayı çevir'], recast: ['Yenile', '3 yeni parça al'], flare: ['Parla', '3×3 alanı temizle'] },
  tut: ['Parçayı boşluğa sürükle. Dolan satır ya da sütun silinir.', 'Aynı renkten 6 taş bir sırada Uyum yapar: üç kat puan ve bol enerji.', 'Gösterge doldu! Bir güç seç ve zor an için sakla.', 'Hazırsın'],
  tutEnd: 'Rengi planla, tahtayı açık tut, gücünü hiçbir parça sığmadığında kullan.', letsGo: 'Oynayalım', skip: 'Geç',
  rules: [
    ['hand-pointing-up', 'Sıraları doldur', 'Parçaları tahtaya sürükle. Dolan satır ya da sütun silinir. 3 parça bitince yenileri gelir.'],
    ['creation', 'Uyum', 'Aynı renkten en az 6 taşlı sıra 3 kat puan verir ve Prizma göstergesini doldurur. 8 taş da aynıysa 5 kat.'],
    ['flash', 'Seri', 'Sık sıra sil, çarpanın ×3’e kadar büyüsün. Sıra silmeden geçen üç hamle seriyi sıfırlar.'],
    ['white-balance-sunny', 'Güçler', 'Gösterge dolunca Döndür, Yenile ya da Parla’yı seç. Gerekene kadar sakla.'],
    ['tray-arrow-down', 'Sakla', 'Bir parçayı sonraya bırakmak için Sakla’ya sürükle.'],
    ['calendar-star', 'Günün Prizması', 'Her gün herkese aynı tahta ve aynı parçalar. Hedefe ulaş, serini büyüt.'],
    ['castle', 'Kırık Prizma Kulesi', 'Puan hedefi ve parça sınırı olan 12 katı tırman. Katlar arasında bir mercek al. Her dördüncü katta bir Bekçi bir kuralı bozar.'],
  ],
  acts: ['Cam Basamaklar', 'Mor Galeri', 'Ters Işık'],
  story: 'Bulutların arasından camdan bir kule yükseliyor. Tepesindeki Büyük Prizma bir zamanlar dünyayı aydınlatırdı. Şimdi on iki kata dağılmış durumda. Sen Işık Haritacısı’sın. Tırman.',
  takeFirst: 'Bir mercek al. Bütün tırmanış boyunca kuralları esnetir.', take: 'Cam tüccarı Vitra üç mercek uzatıyor. Birini al.',
  floor: (n) => `${n}. kat`, goal: (t, l) => `${l} parçada ${t} puan`,
  cleared: (n) => `${n}. kat geçildi`, wardenDown: 'Bekçi yenildi', climbOn: 'Tırmanmaya devam', seeClimb: 'Tırmanışı gör',
  won: 'Prizma yeniden bütün', lost: 'Kule seni aşağı attı', floors: 'kat', points: 'puan', lenses: 'mercek', newClimb: 'Yeni tırmanış',
  highest: 'En yüksek tırmanışın', bestClimb: 'En iyi tırmanış puanın', unlockedLens: 'Kule hatırlıyor. Yeni mercek:', page: (n) => `Günlük sayfası ${n}/3`,
  warden: {
    column: ['Sütun Bekçisi', 'Burada satırlar silinmez. Yalnızca sütunlar sayılır.'], violet: ['Ağır Mor', 'Her el ağır bir mor parça gelir, mor sıralar Uyum sayılmaz.'],
    tide: ['Ters Gelgit', 'Parçaların her hamlede döner, Sakla kilitli.'],
  },
  journal: [
    'İlk Bekçi’yi yendim. Sütunlarının arasında, el yazısı benimkine çok benzeyen bir not vardı: “Bu sefer Prizma’ya dokunma.”',
    'Ağır Mor adımı biliyordu. Prizma’nın hiç düşmediğini söyledi. Biri onu kulenin kenarına taşıyıp bırakmış.',
    'Tepede Bekçi döndü, yüzü benim yüzümdü. Bu gece parçaları yerine koyuyorum ve ışık eve dönüyor.',
  ],
  lens: {
    spark: ['Kıvılcım', 'Sildiğin her sıra +25 puan.'], amber: ['Kehribar Mercek', 'İçinde sarı taş olan her silinen sıra +40.'],
    patience: ['Sabır Taşı', 'Serin 3 değil 5 boş hamleye dayanır.'], twin: ['İkiz Işık', 'Aynı anda 2 ya da daha çok sıra ×1,3 puan.'],
    breath: ['Derin Nefes', 'Her katta +3 parça.'], sand: ['Kum Tanesi', 'Her el tek karelik bir parça gelir.'],
    quick: ['Hızlı Prizma', 'Gösterge %50 daha hızlı dolar.'], seed: ['Işık Tohumu', 'Her kat yarı dolu göstergeyle başlar.'],
    mirror: ['Ayna Mercek', 'Uyum için aynı renkten 5 taş yeter.'], heart: ['Prizma Kalbi', 'Her Uyum sırası bir ek parça verir.'],
    rainbow: ['Gökkuşağı', 'Beş rengi de içeren silinen sıra +60.'], wildfire: ['Yangın', 'Seri daha hızlı büyür, ×4’e çıkar.'],
    crystal: ['Kristal', 'Tahtayı boşaltmak 3 kat değerli.'], heavy: ['Ağır El', 'Beş karelik parça koymak +20.'],
    golden: ['Altın Oran', 'Uyum 4 kat, saf sıra 6 kat puan.'], shield: ['Cam Kalkan', 'Kat başına bir kez, sığmayan parçalar yenilenir.'],
  },
};

export const turkish = getLocales()[0]?.languageCode === 'tr';
export const t = turkish ? tr : en;
/** 12345 → 12.345 in Turkish, 12,345 in English. Hermes on some phones lacks number formats, so it is done by hand. */
export const num = (n: number): string => String(n).replace(/\B(?=(\d{3})+$)/g, turkish ? '.' : ',');
export const dec = (n: number): string => { const s = n.toFixed(1).replace(/\.0$/, ''); return turkish ? s.replace('.', ',') : s; };
