class WindowDropGuard {
  bool _exportEntered = false;

  bool enter({required bool exporting}) {
    _exportEntered = exporting;
    return !exporting;
  }

  bool finish({required bool exporting}) {
    final accept = !_exportEntered && !exporting;
    _exportEntered = false;
    return accept;
  }
}
