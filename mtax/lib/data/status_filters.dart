enum ReturnStatusFilter {
  all,
  draft,
  submitted;

  String get label {
    switch (this) {
      case ReturnStatusFilter.all:
        return 'All';
      case ReturnStatusFilter.draft:
        return 'Draft';
      case ReturnStatusFilter.submitted:
        return 'Submitted';
    }
  }

  String? get apiValue {
    switch (this) {
      case ReturnStatusFilter.all:
        return null;
      case ReturnStatusFilter.draft:
        return 'Draft';
      case ReturnStatusFilter.submitted:
        return 'Submitted';
    }
  }
}
