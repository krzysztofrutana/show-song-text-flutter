/// Names (song titles, playlist names) are the same when they differ only in
/// letter case or surrounding spaces - "Rock " and "rock" would be
/// indistinguishable in a list.
bool isSameName(String a, String b) =>
    a.trim().toLowerCase() == b.trim().toLowerCase();
