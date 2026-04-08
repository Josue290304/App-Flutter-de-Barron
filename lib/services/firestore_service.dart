import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _uid => _auth.currentUser!.uid;

  CollectionReference get _accountsRef =>
      _db.collection('users').doc(_uid).collection('accounts');

  // ── CREATE ──────────────────────────────────────────
  Future<void> addAccount(Map<String, dynamic> data) async {
    // logmod se agrega separado para evitar conflicto de tipos
    await _accountsRef.add({
      ...data,
      'logmod': FieldValue.serverTimestamp(),
    });
  }

  // ── READ ─────────────────────────────────────────────
  Stream<QuerySnapshot> getAccounts() {
    return _accountsRef
        .orderBy('logmod', descending: true)
        .snapshots();
  }

  // ── UPDATE ───────────────────────────────────────────
  Future<void> updateAccount(String docId, Map<String, dynamic> data) async {
    await _accountsRef.doc(docId).update({
      ...data,
      'logmod': FieldValue.serverTimestamp(),
    });
  }

  // ── DELETE ───────────────────────────────────────────
  Future<void> deleteAccount(String docId) async {
    await _accountsRef.doc(docId).delete();
  }
}