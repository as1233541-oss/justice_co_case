// Picks the number of grid columns from the available width (in dp):
//   phone           < 600   -> 2 columns
//   tablet portrait 600-899 -> 4 columns
//   tablet wide     >= 900  -> 5 columns
int columnsForWidth(double width) {
  if (width < 600) return 2;
  if (width < 900) return 4;
  return 5;
}
