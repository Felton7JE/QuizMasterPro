enum ConnectionType {
  online('online'),
  hotspot('hotspot');

  const ConnectionType(this.value);
  final String value;
}

enum GameCategory {
  math('math'),
  portuguese('portuguese'),
  history('history'),
  geography('geography'),
  science('science'),
  english('english'),
  mixed('mixed');

  const GameCategory(this.value);
  final String value;
}

enum GameMode { 
  TEAM('TEAM'),
  DUEL('DUEL'),
  CLASSIC('CLASSIC'),
  KAHOOT('KAHOOT');
  
  const GameMode(this.value);
  final String value;
  
  static GameMode fromString(String value) {
    return GameMode.values.firstWhere(
      (e) => e.value == value,
      orElse: () => GameMode.CLASSIC,
    );
  }
}

enum Difficulty { 
  EASY('EASY'), 
  MEDIUM('MEDIUM'), 
  HARD('HARD');
  
  const Difficulty(this.value);
  final String value;
  
  static Difficulty fromString(String value) {
    return Difficulty.values.firstWhere((e) => e.value == value);
  }
}

enum RoomStatus { 
  WAITING('WAITING'), 
  STARTING('STARTING'), 
  IN_PROGRESS('IN_PROGRESS'), 
  FINISHED('FINISHED');
  
  const RoomStatus(this.value);
  final String value;
  
  static RoomStatus fromString(String value) {
    return RoomStatus.values.firstWhere((e) => e.value == value);
  }
}

enum TeamColor { 
  RED('RED', 'A', 'Equipa Vermelha'), 
  BLUE('BLUE', 'B', 'Equipa Azul'), 
  GREEN('GREEN', 'C', 'Equipa Verde'), 
  YELLOW('YELLOW', 'D', 'Equipa Amarela'),
  PURPLE('PURPLE', 'E', 'Equipa Roxa'),
  ORANGE('ORANGE', 'F', 'Equipa Laranja');
  
  const TeamColor(this.value, this.backendCode, this.displayName);
  final String value;
  final String backendCode;
  final String displayName;
  
  static List<TeamColor> activeTeams(int teamCount) {
    final count = teamCount.clamp(2, TeamColor.values.length);
    return TeamColor.values.sublist(0, count);
  }
  
  static TeamColor fromString(String value) {
    // Mapeia valores do backend (A..F) para valores do frontend
    switch (value.toUpperCase()) {
      case 'A':
        return TeamColor.RED;
      case 'B':
        return TeamColor.BLUE;
      case 'C':
        return TeamColor.GREEN;
      case 'D':
        return TeamColor.YELLOW;
      case 'E':
        return TeamColor.PURPLE;
      case 'F':
        return TeamColor.ORANGE;
      default:
        return TeamColor.values.firstWhere(
          (e) => e.value == value.toUpperCase(), 
          orElse: () => TeamColor.RED,
        );
    }
  }
}

enum CategoryAssignmentMode {
  AUTO('AUTO'), // Automático - sorteio aleatório
  MANUAL('MANUAL'); // Manual - jogador escolhe

  const CategoryAssignmentMode(this.value);
  final String value;

  static CategoryAssignmentMode fromString(String value) {
    return CategoryAssignmentMode.values.firstWhere(
      (e) => e.value == value,
      orElse: () => CategoryAssignmentMode.AUTO,
    );
  }
}

class RoomModel {
  final String id;
  final String roomCode;
  final String roomName;
  final String? password;
  final GameMode gameMode;
  final Difficulty difficulty;
  final int maxPlayers;
  final int teamCount;
  final int questionTime;
  final int questionCount;
  final List<String> categories;
  final String? assignmentType; // Pode ser null
  final CategoryAssignmentMode? categoryAssignmentMode; // Nova propriedade
  final bool allowSpectators;
  final bool enableChat;
  final bool showRealTimeRanking;
  final bool allowReconnection;
  final int? entryFee;
  final RoomStatus status;
  final String? hostId; // Pode ser null
  final String? hostName; // Novo campo
  final String? gameId;
  final List<PlayerInRoom> players;
  final int? currentPlayers; // Novo campo
  final bool? isPrivate; // Novo campo
  final DateTime createdAt;
  final DateTime? startsAt; // NEW: início sincronizado do countdown (opcional)

  bool get isPasswordProtected => (password != null && password!.isNotEmpty) || (isPrivate == true);

  RoomModel({
    required this.id,
    required this.roomCode,
    required this.roomName,
    this.password,
    required this.gameMode,
    required this.difficulty,
    required this.maxPlayers,
    this.teamCount = 2,
    required this.questionTime,
    required this.questionCount,
    required this.categories,
    this.assignmentType,
    this.categoryAssignmentMode, // Adicionar ao construtor
    required this.allowSpectators,
    required this.enableChat,
    required this.showRealTimeRanking,
    required this.allowReconnection,
    this.entryFee,
    required this.status,
    this.hostId,
    this.hostName,
    this.gameId,
    required this.players,
    this.currentPlayers,
    this.isPrivate,
    required this.createdAt,
  this.startsAt,
  });

  factory RoomModel.fromJson(Map<String, dynamic> json) {
    DateTime? parseStartsAt(dynamic v) {
      if (v == null) return null;
      if (v is int) {
        // epoch millis
        return DateTime.fromMillisecondsSinceEpoch(v, isUtc: true).toLocal();
      }
      if (v is String) {
        return DateTime.tryParse(v);
      }
      return null;
    }

    return RoomModel(
      id: json['id']?.toString() ?? '',
      roomCode: json['roomCode'] ?? '',
      roomName: json['roomName'] ?? '',
      password: json['password'],
      gameMode: GameMode.fromString(json['gameMode'] ?? 'TEAM'),
      difficulty: Difficulty.fromString(json['difficulty'] ?? 'MEDIUM'),
      maxPlayers: json['maxPlayers'] ?? 4,
      teamCount: (json['teamCount'] as num?)?.toInt() ?? 2,
      questionTime: json['questionTime'] ?? 30,
      questionCount: json['questionCount'] ?? 10,
      categories: json['categories'] != null 
        ? (json['categories'] as List).map((category) {
            if (category is Map) {
              // Se for um objeto de categoria, pega o nome com segurança
              final name = (category['name'] ?? category['displayName'] ?? '').toString();
              return name.isNotEmpty ? name : category.toString();
            } else {
              // Se já for uma string, mantém
              return category.toString();
            }
          }).toList()
        : [],
      assignmentType: json['assignmentType'],
      categoryAssignmentMode: json['categoryAssignmentMode'] != null 
        ? CategoryAssignmentMode.fromString(json['categoryAssignmentMode'])
        : null,
      allowSpectators: json['allowSpectators'] ?? false,
      enableChat: json['enableChat'] ?? true,
      showRealTimeRanking: json['showRealTimeRanking'] ?? true,
      allowReconnection: json['allowReconnection'] ?? true,
      entryFee: json['entryFee'],
      status: RoomStatus.fromString(json['status'] ?? 'WAITING'),
      hostId: json['hostId']?.toString(),
      hostName: json['hostName'],
      gameId: json['gameId']?.toString(),
      players: (json['players'] as List?)?.map((p) => PlayerInRoom.fromJson(p)).toList() ?? [],
      currentPlayers: json['currentPlayers'],
      isPrivate: json['isPrivate'],
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : DateTime.now(),
  startsAt: parseStartsAt(json['startsAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'roomCode': roomCode,
      'roomName': roomName,
      'password': password,
      'gameMode': gameMode.value,
      'difficulty': difficulty.value,
      'maxPlayers': maxPlayers,
      'teamCount': teamCount,
      'questionTime': questionTime,
      'questionCount': questionCount,
      'categories': categories,
      'assignmentType': assignmentType,
      'categoryAssignmentMode': categoryAssignmentMode?.value,
      'allowSpectators': allowSpectators,
      'enableChat': enableChat,
      'showRealTimeRanking': showRealTimeRanking,
      'allowReconnection': allowReconnection,
      'entryFee': entryFee,
      'status': status.value,
      'hostId': hostId,
      'hostName': hostName,
      'gameId': gameId,
      'players': players.map((p) => p.toJson()).toList(),
      'currentPlayers': currentPlayers,
      'isPrivate': isPrivate,
      'createdAt': createdAt.toIso8601String(),
  'startsAt': startsAt?.toIso8601String(),
    };
  }
}

class CreateRoomRequest {
  final String roomName;
  final String? password;
  final GameMode gameMode;
  final Difficulty difficulty;
  final int maxPlayers;
  final int teamCount;
  final int questionTime;
  final int questionCount;
  final List<int> categoryIds; // MUDANÇA: De List<String> categories para List<int> categoryIds
  final String assignmentType;
  final String? categoryAssignmentMode; // Nova propriedade
  final bool allowSpectators;
  final bool enableChat;
  final bool showRealTimeRanking;
  final bool allowReconnection;
  final int? entryFee;
  final int hostId; // Changed from String to int
  final String? studyShareCode;

  CreateRoomRequest({
    required this.roomName,
    this.password,
    required this.gameMode,
    required this.difficulty,
    required this.maxPlayers,
    this.teamCount = 2,
    required this.questionTime,
    required this.questionCount,
    required this.categoryIds, // MUDANÇA
    required this.assignmentType,
    this.categoryAssignmentMode, // Adicionar ao construtor
    required this.allowSpectators,
    required this.enableChat,
    required this.showRealTimeRanking,
    required this.allowReconnection,
    this.entryFee,
    required this.hostId,
    this.studyShareCode,
  });

  Map<String, dynamic> toJson() {
    return {
      'roomName': roomName, // ✅ Corrigido: usar "roomName" para corresponder ao backend
      'password': password,
      'gameMode': gameMode.value,
      'difficulty': difficulty.value,
      'maxPlayers': maxPlayers,
      'teamCount': teamCount,
      'questionTime': questionTime,
      'questionCount': questionCount,
      'categoryIds': categoryIds, // MUDANÇA: Enviar IDs em vez de strings
      'assignmentType': assignmentType,
      'categoryAssignmentMode': categoryAssignmentMode, // Adicionar ao JSON
      'allowSpectators': allowSpectators,
      'enableChat': enableChat,
      'showRealTimeRanking': showRealTimeRanking,
      'allowReconnection': allowReconnection,
      'entryFee': entryFee,
      'hostId': hostId,
      if (studyShareCode != null && studyShareCode!.isNotEmpty)
        'studyShareCode': studyShareCode,
    };
  }
}

class PlayerInRoom {
  final String userId;
  final String username;
  final String fullName;
  final String? avatar;
  final TeamColor? team;
  final String? assignedCategory; // Nova propriedade para disciplina atribuída
  final bool isReady;
  final bool isHost;
  final int? activeBannerId;
  final int? activePhraseId;
  final int? activeAvatarId;
  final int? activeFrameId;
  final bool isVip;

  PlayerInRoom({
    required this.userId,
    required this.username,
    required this.fullName,
    this.avatar,
    this.team,
    this.assignedCategory, // Adicionar ao construtor
    required this.isReady,
    required this.isHost,
    this.activeBannerId,
    this.activePhraseId,
    this.activeAvatarId,
    this.activeFrameId,
    this.isVip = false,
  });

  factory PlayerInRoom.fromJson(Map<String, dynamic> json) {
    // assignedCategory pode vir como String ou como objeto { id, name, ... }
    String? parseAssignedCategory(dynamic v) {
      if (v == null) return null;
      if (v is String) return v;
      if (v is Map) {
        final name = v['name'] ?? v['displayName'];
        return name?.toString();
      }
      return v.toString();
    }

    return PlayerInRoom(
      userId: json['userId']?.toString() ?? '',
      username: json['username'] ?? '',
      fullName: json['fullName'] ?? '',
      avatar: json['avatar'],
      team: json['team'] != null ? TeamColor.fromString(json['team']) : null,
      assignedCategory: parseAssignedCategory(json['assignedCategory']),
      isReady: json['isReady'] ?? false,
      isHost: json['isHost'] ?? false,
      activeBannerId: json['activeBannerId'],
      activePhraseId: json['activePhraseId'],
      activeAvatarId: json['activeAvatarId'],
      activeFrameId: json['activeFrameId'],
      isVip: json['isVip'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'username': username,
      'fullName': fullName,
      'avatar': avatar,
      'team': team?.value,
      'assignedCategory': assignedCategory, // Adicionar ao JSON
      'isReady': isReady,
      'isHost': isHost,
      'activeBannerId': activeBannerId,
      'activePhraseId': activePhraseId,
      'activeAvatarId': activeAvatarId,
      'activeFrameId': activeFrameId,
      'isVip': isVip,
    };
  }
}
