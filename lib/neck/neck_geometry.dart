import '../models/notes.dart';

/// One position on the neck board: which string, which fret.
class NeckCell {
  final int stringIndex; // 0 = 6th string, the lowest
  final int fret; // 0 = open string

  const NeckCell(this.stringIndex, this.fret);

  int midiOn(Tuning tuning) => tuning.openMidis[stringIndex] + fret;
}

const double labelWidth = 46;
const double rowHeight = 40;

/// Strip above and below the board holding the fret numbers.
const double numbersHeight = 20;

/// Smallest width a fret column gets before the board starts scrolling
/// sideways. Without it, twenty-four frets on a phone are unreadable.
const double minCellWidth = 34;

/// Frets carrying a single inlay dot, and the two that carry a pair.
const Set<int> singleDots = {3, 5, 7, 9, 15, 17, 19, 21};
const Set<int> doubleDots = {12, 24};

/// The thin string on top, the bass at the bottom.
double stringY(int stringIndex) =>
    numbersHeight + rowHeight * (5 - stringIndex + 0.5);

double columnX(int fret, double cellWidth) =>
    labelWidth + (fret + 0.5) * cellWidth;
