import 'package:contracts/contracts.dart';

import '../messages.g.dart';

/// Android never says "blocked" itself. After one refusal it offers to explain
/// and asks again; after the second it stays silent. Closing the question
/// without an answer is not a refusal, so the system can still ask.
PhotoAccess photoAccessFrom(PermissionFacts facts) {
  if (facts.all) return PhotoAccess.full;
  if (facts.selected) return PhotoAccess.selectedOnly;
  if (facts.refused && facts.wouldExplain == false) return PhotoAccess.blocked;
  if (facts.asked || facts.refused) return PhotoAccess.denied;
  return PhotoAccess.notAsked;
}

/// Whether the phone shows us anything with this answer.
bool canReadWith(PhotoAccess access) =>
    access == PhotoAccess.full || access == PhotoAccess.selectedOnly;
