import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/user.dart';
import '../models/blood_request.dart';
import '../models/donation.dart';
import '../models/notification.dart' as CustomNotification;
import '../models/chat_message.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('reddrop.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        bloodType TEXT NOT NULL,
        profilePic TEXT,
        password TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE blood_requests (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId INTEGER NOT NULL,
        bloodType TEXT NOT NULL,
        status TEXT NOT NULL,
        requestDate TEXT NOT NULL,
        FOREIGN KEY (userId) REFERENCES users (id)
      )
    ''');

    await db.execute('''
      CREATE TABLE donations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId INTEGER NOT NULL,
        bloodType TEXT NOT NULL,
        date TEXT NOT NULL,
        status TEXT NOT NULL,
        FOREIGN KEY (userId) REFERENCES users (id)
      )
    ''');

    await db.execute('''
      CREATE TABLE notifications (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId INTEGER NOT NULL,
        message TEXT NOT NULL,
        isRead INTEGER NOT NULL DEFAULT 0,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (userId) REFERENCES users (id)
      )
    ''');

    await db.execute('''
      CREATE TABLE chat_messages (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        senderId INTEGER NOT NULL,
        receiverId INTEGER NOT NULL,
        message TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        FOREIGN KEY (senderId) REFERENCES users (id),
        FOREIGN KEY (receiverId) REFERENCES users (id)
      )
    ''');
  }

  // User CRUD Operations
  Future<int> createUser(User user, String password) async {
    final db = await instance.database;
    final userMap = user.toMap();
    userMap['password'] = password;
    return await db.insert('users', userMap);
  }

  Future<User?> getUserByEmail(String email) async {
    final db = await instance.database;
    final maps = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
    );
    if (maps.isNotEmpty) {
      return User.fromMap(maps.first);
    }
    return null;
  }

  Future<User?> authenticateUser(String email, String password) async {
    final db = await instance.database;
    final maps = await db.query(
      'users',
      where: 'email = ? AND password = ?',
      whereArgs: [email, password],
    );
    if (maps.isNotEmpty) {
      return User.fromMap(maps.first);
    }
    return null;
  }

  Future<int> updateUser(User user) async {
    final db = await instance.database;
    return await db.update(
      'users',
      user.toMap(),
      where: 'id = ?',
      whereArgs: [user.id],
    );
  }

  Future<List<User>> getUsersByBloodType(String bloodType) async {
    final db = await instance.database;
    final maps = await db.query(
      'users',
      where: 'bloodType = ?',
      whereArgs: [bloodType],
    );
    return maps.map((map) => User.fromMap(map)).toList();
  }

  // Blood Request CRUD Operations
  Future<int> createBloodRequest(BloodRequest request) async {
    final db = await instance.database;
    final requestId = await db.insert('blood_requests', request.toMap());

    final matchingUsers = await getUsersByBloodType(request.bloodType);
    final requester = await getUserById(request.userId);
    for (var user in matchingUsers) {
      if (user.id != request.userId) {
        await createNotification(CustomNotification.Notification(
          userId: user.id!,
          message: '${requester?.name} has requested ${request.bloodType} blood.',
          createdAt: DateTime.now().toIso8601String(),
        ));
      }
    }

    return requestId;
  }

  Future<int> createBloodRequestForDonor(BloodRequest request, int donorId) async {
    final db = await instance.database;
    final requestId = await db.insert('blood_requests', request.toMap());

    final requester = await getUserById(request.userId);
    if (requester != null) {
      await createNotification(CustomNotification.Notification(
        userId: donorId,
        message: '${requester.name} has requested ${request.bloodType} blood from you.',
        createdAt: DateTime.now().toIso8601String(),
      ));
    }

    return requestId;
  }

  Future<List<BloodRequest>> getBloodRequestsByUser(int userId) async {
    final db = await instance.database;
    final maps = await db.query(
      'blood_requests',
      where: 'userId = ?',
      whereArgs: [userId],
    );
    return maps.map((map) => BloodRequest.fromMap(map)).toList();
  }

  Future<List<BloodRequest>> getAllBloodRequests() async {
    final db = await instance.database;
    final maps = await db.query('blood_requests');
    return maps.map((map) => BloodRequest.fromMap(map)).toList();
  }

  Future<int> updateBloodRequest(BloodRequest request) async {
    final db = await instance.database;
    return await db.update(
      'blood_requests',
      request.toMap(),
      where: 'id = ?',
      whereArgs: [request.id],
    );
  }

  // Donation CRUD Operations
  Future<int> createDonation(Donation donation) async {
    final db = await instance.database;
    return await db.insert('donations', donation.toMap());
  }

  Future<List<Donation>> getDonationsByUser(int userId) async {
    final db = await instance.database;
    final maps = await db.query(
      'donations',
      where: 'userId = ?',
      whereArgs: [userId],
    );
    return maps.map((map) => Donation.fromMap(map)).toList();
  }

  // Notification CRUD Operations
  Future<int> createNotification(CustomNotification.Notification notification) async {
    final db = await instance.database;
    return await db.insert('notifications', notification.toMap());
  }

  Future<List<CustomNotification.Notification>> getNotificationsByUser(int userId) async {
    final db = await instance.database;
    final maps = await db.query(
      'notifications',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'createdAt DESC',
    );
    return maps.map((map) => CustomNotification.Notification.fromMap(map)).toList();
  }

  Future<int> markNotificationAsRead(int id) async {
    final db = await instance.database;
    return await db.update(
      'notifications',
      {'isRead': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> getUnreadNotificationCount(int userId) async {
    final db = await instance.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) FROM notifications WHERE userId = ? AND isRead = 0',
      [userId],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // Chat Message CRUD Operations
  Future<int> createChatMessage(ChatMessage message) async {
    final db = await instance.database;
    final messageId = await db.insert('chat_messages', message.toMap());

    // Create a notification for the receiver
    final sender = await getUserById(message.senderId);
    if (sender != null) {
      await createNotification(CustomNotification.Notification(
        userId: message.receiverId,
        message: 'New message from ${sender.name}',
        createdAt: DateTime.now().toIso8601String(),
      ));
    }

    return messageId;
  }

  Future<List<ChatMessage>> getChatMessages(int senderId, int receiverId) async {
    final db = await instance.database;
    final maps = await db.query(
      'chat_messages',
      where: '(senderId = ? AND receiverId = ?) OR (senderId = ? AND receiverId = ?)',
      whereArgs: [senderId, receiverId, receiverId, senderId],
      orderBy: 'timestamp ASC',
    );
    return maps.map((map) => ChatMessage.fromMap(map)).toList();
  }

  Future<ChatMessage?> getLastMessage(int userId1, int userId2) async {
    final db = await instance.database;
    final maps = await db.query(
      'chat_messages',
      where: '(senderId = ? AND receiverId = ?) OR (senderId = ? AND receiverId = ?)',
      whereArgs: [userId1, userId2, userId2, userId1],
      orderBy: 'timestamp DESC',
      limit: 1,
    );
    if (maps.isNotEmpty) {
      return ChatMessage.fromMap(maps.first);
    }
    return null;
  }

  Future<User?> getUserById(int id) async {
    final db = await instance.database;
    final maps = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return User.fromMap(maps.first);
    }
    return null;
  }

  Future close() async {
    final db = await instance.database;
    _database = null;
    return db.close();
  }
}