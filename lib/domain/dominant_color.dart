import 'dart:math' as math;

import 'color_math.dart';
import 'named_color.dart';

class Cluster {
  const Cluster(this.center, this.count);

  final Lab center;
  final int count;
}

/// Главный цвет вещи по списку пикселей [r, g, b, r, g, b, ...].
///
/// 1. Пиксели переводятся в Lab.
/// 2. k-means делит их на несколько групп: основной цвет, принт,
///    тени и складки обычно попадают в разные группы.
/// 3. Центр каждой группы приводится к ближайшему цвету палитры.
/// 4. Побеждает тот цвет палитры, за которого «проголосовало»
///    больше всего пикселей. Тени одного цвета складываются вместе,
///    а небольшой принт другого цвета проигрывает.
NamedColor dominantNamedColor(List<int> rgb, {int k = 4}) {
  final n = rgb.length ~/ 3;
  if (n == 0) {
    throw ArgumentError('Нет пикселей для анализа цвета');
  }
  final points = List<Lab>.generate(
    n,
    (i) => rgbToLab(rgb[3 * i], rgb[3 * i + 1], rgb[3 * i + 2]),
  );

  final votes = <NamedColor, int>{};
  for (final cluster in kMeans(points, k: math.min(k, n))) {
    final color = NamedColor.nearest(cluster.center);
    votes[color] = (votes[color] ?? 0) + cluster.count;
  }

  NamedColor? best;
  var bestVotes = -1;
  for (final c in NamedColor.values) {
    final v = votes[c] ?? 0;
    if (v > bestVotes) {
      bestVotes = v;
      best = c;
    }
  }
  return best!;
}

List<Cluster> kMeans(List<Lab> points,
    {required int k, int maxIterations = 20}) {
  final centers = <Lab>[_closestToMean(points)];
  while (centers.length < k) {
    var farthest = -1;
    var farthestDist = 0.0;
    for (var i = 0; i < points.length; i++) {
      var nearest = double.infinity;
      for (final c in centers) {
        final d = labDistanceSq(points[i], c);
        if (d < nearest) nearest = d;
      }
      if (nearest > farthestDist) {
        farthestDist = nearest;
        farthest = i;
      }
    }
    if (farthest < 0) break;
    centers.add(points[farthest]);
  }

  final assignment = List<int>.filled(points.length, -1);
  for (var iter = 0; iter < maxIterations; iter++) {
    var changed = false;
    for (var i = 0; i < points.length; i++) {
      var best = 0;
      var bestDist = double.infinity;
      for (var j = 0; j < centers.length; j++) {
        final d = labDistanceSq(points[i], centers[j]);
        if (d < bestDist) {
          bestDist = d;
          best = j;
        }
      }
      if (assignment[i] != best) {
        assignment[i] = best;
        changed = true;
      }
    }
    if (!changed) break;

    final sumL = List<double>.filled(centers.length, 0);
    final sumA = List<double>.filled(centers.length, 0);
    final sumB = List<double>.filled(centers.length, 0);
    final count = List<int>.filled(centers.length, 0);
    for (var i = 0; i < points.length; i++) {
      final j = assignment[i];
      sumL[j] += points[i].l;
      sumA[j] += points[i].a;
      sumB[j] += points[i].b;
      count[j]++;
    }
    for (var j = 0; j < centers.length; j++) {
      if (count[j] > 0) {
        centers[j] = Lab(sumL[j] / count[j], sumA[j] / count[j], sumB[j] / count[j]);
      }
    }
  }

  final counts = List<int>.filled(centers.length, 0);
  for (final j in assignment) {
    counts[j]++;
  }
  return [
    for (var j = 0; j < centers.length; j++)
      if (counts[j] > 0) Cluster(centers[j], counts[j]),
  ];
}

Lab _closestToMean(List<Lab> points) {
  var l = 0.0, a = 0.0, b = 0.0;
  for (final p in points) {
    l += p.l;
    a += p.a;
    b += p.b;
  }
  final mean = Lab(l / points.length, a / points.length, b / points.length);
  var best = points.first;
  var bestDist = double.infinity;
  for (final p in points) {
    final d = labDistanceSq(p, mean);
    if (d < bestDist) {
      bestDist = d;
      best = p;
    }
  }
  return best;
}