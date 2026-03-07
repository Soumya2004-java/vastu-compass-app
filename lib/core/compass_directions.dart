class CompassPoint {
  const CompassPoint({required this.shortLabel, required this.longLabel});

  final String shortLabel;
  final String longLabel;
}

class CompassDirections {
  static const List<CompassPoint> points32 = [
    CompassPoint(shortLabel: 'N', longLabel: 'North'),
    CompassPoint(shortLabel: 'NbE', longLabel: 'North by East'),
    CompassPoint(shortLabel: 'NNE', longLabel: 'North-Northeast'),
    CompassPoint(shortLabel: 'NEbN', longLabel: 'Northeast by North'),
    CompassPoint(shortLabel: 'NE', longLabel: 'Northeast'),
    CompassPoint(shortLabel: 'NEbE', longLabel: 'Northeast by East'),
    CompassPoint(shortLabel: 'ENE', longLabel: 'East-Northeast'),
    CompassPoint(shortLabel: 'EbN', longLabel: 'East by North'),
    CompassPoint(shortLabel: 'E', longLabel: 'East'),
    CompassPoint(shortLabel: 'EbS', longLabel: 'East by South'),
    CompassPoint(shortLabel: 'ESE', longLabel: 'East-Southeast'),
    CompassPoint(shortLabel: 'SEbE', longLabel: 'Southeast by East'),
    CompassPoint(shortLabel: 'SE', longLabel: 'Southeast'),
    CompassPoint(shortLabel: 'SEbS', longLabel: 'Southeast by South'),
    CompassPoint(shortLabel: 'SSE', longLabel: 'South-Southeast'),
    CompassPoint(shortLabel: 'SbE', longLabel: 'South by East'),
    CompassPoint(shortLabel: 'S', longLabel: 'South'),
    CompassPoint(shortLabel: 'SbW', longLabel: 'South by West'),
    CompassPoint(shortLabel: 'SSW', longLabel: 'South-Southwest'),
    CompassPoint(shortLabel: 'SWbS', longLabel: 'Southwest by South'),
    CompassPoint(shortLabel: 'SW', longLabel: 'Southwest'),
    CompassPoint(shortLabel: 'SWbW', longLabel: 'Southwest by West'),
    CompassPoint(shortLabel: 'WSW', longLabel: 'West-Southwest'),
    CompassPoint(shortLabel: 'WbS', longLabel: 'West by South'),
    CompassPoint(shortLabel: 'W', longLabel: 'West'),
    CompassPoint(shortLabel: 'WbN', longLabel: 'West by North'),
    CompassPoint(shortLabel: 'WNW', longLabel: 'West-Northwest'),
    CompassPoint(shortLabel: 'NWbW', longLabel: 'Northwest by West'),
    CompassPoint(shortLabel: 'NW', longLabel: 'Northwest'),
    CompassPoint(shortLabel: 'NWbN', longLabel: 'Northwest by North'),
    CompassPoint(shortLabel: 'NNW', longLabel: 'North-Northwest'),
    CompassPoint(shortLabel: 'NbW', longLabel: 'North by West'),
  ];

  static CompassPoint fromHeading(double heading) {
    final normalized = ((heading % 360) + 360) % 360;
    final index = ((normalized / 11.25).round()) % points32.length;
    return points32[index];
  }
}
