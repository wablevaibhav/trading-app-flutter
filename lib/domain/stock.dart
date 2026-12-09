class Stock {
  const Stock(this.symbol, this.name, this.basePricePaise);
  final String symbol;
  final String name;
  final int basePricePaise;
}

/// The 10 tradable stocks. Starting prices are in paise.
const List<Stock> kStocks = [
  Stock('RELIANCE', 'Reliance Industries', 295000),
  Stock('TCS', 'Tata Consultancy Services', 410000),
  Stock('INFY', 'Infosys', 185000),
  Stock('HDFCBANK', 'HDFC Bank', 165000),
  Stock('ICICIBANK', 'ICICI Bank', 125000),
  Stock('SBIN', 'State Bank of India', 82000),
  Stock('ITC', 'ITC', 47000),
  Stock('LT', 'Larsen & Toubro', 365000),
  Stock('BHARTIARTL', 'Bharti Airtel', 160000),
  Stock('AXISBANK', 'Axis Bank', 118000),
];

final Map<String, Stock> kStocksBySymbol = {for (final s in kStocks) s.symbol: s};
