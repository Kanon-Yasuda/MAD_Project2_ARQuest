import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/leaderboard_model.dart';

class LeaderboardService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get leaderboard query
  Query<Map<String, dynamic>> _leaderboardQuery() {
    return _db
        .collection('leaderboard')
        .orderBy('totalPoints', descending: true)
        .limit(50);
  }

  // Get top 50 players
  Future<List<LeaderboardModel>> getLeaderboard() async {
    final snapshot = await _leaderboardQuery().get();

    return snapshot.docs
        .map((doc) => LeaderboardModel.fromMap(doc.data()))
        .toList();
  }

  // Listen to real-time leaderboard updates
  Stream<List<LeaderboardModel>> getLeaderboardStream() {
    return _leaderboardQuery().snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => LeaderboardModel.fromMap(doc.data()))
          .toList(),
    );
  }

  // Get current user's leaderboard information
  Future<LeaderboardModel?> getMyLeaderboard() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in');
    }

    final doc = await _db.collection('leaderboard').doc(user.uid).get();

    if (!doc.exists) {
      return null;
    }

    return LeaderboardModel.fromMap(doc.data()!);
  }

  // Get current user's rank
  Future<int?> getMyRank() async {
    final player = await getMyLeaderboard();

    if (player == null) {
      return null;
    }

    final snapshot = await _db
        .collection('leaderboard')
        .where('totalPoints', isGreaterThan: player.totalPoints)
        .count()
        .get();

    return (snapshot.count ?? 0) + 1;
  }

  // Calculate ranks for a sorted leaderboard
  List<int> calculateRanks(List<LeaderboardModel> players) {
    final ranks = <int>[];

    for (int i = 0; i < players.length; i++) {
      if (i == 0) {
        ranks.add(1);
      } else if (players[i].totalPoints == players[i - 1].totalPoints) {
        ranks.add(ranks[i - 1]);
      } else {
        ranks.add(i + 1);
      }
    }

    return ranks;
  }
}
