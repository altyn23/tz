class Specialty {
  const Specialty({required this.id, required this.name});

  final String id;
  final String name;

  factory Specialty.fromJson(Map<String, dynamic> json) {
    return Specialty(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}

class Slot {
  const Slot({
    required this.id,
    required this.startTime,
    required this.endTime,
  });

  final String id;
  final DateTime startTime;
  final DateTime endTime;

  factory Slot.fromJson(Map<String, dynamic> json) {
    return Slot(
      id: json['id'] as String? ?? '',
      startTime: DateTime.parse(json['startTime'] as String),
      endTime: DateTime.parse(json['endTime'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime.toIso8601String(),
    };
  }
}

class Doctor {
  const Doctor({
    required this.id,
    required this.name,
    required this.specialty,
    required this.rating,
    required this.reviewCount,
    required this.experience,
    required this.price,
    required this.avatar,
    required this.education,
    required this.description,
    required this.achievements,
    required this.todaySlots,
  });

  final String id;
  final String name;
  final String specialty;
  final double rating;
  final int reviewCount;
  final int experience;
  final int price;
  final String avatar;
  final String education;
  final String description;
  final List<String> achievements;
  final List<Slot> todaySlots;

  factory Doctor.fromJson(Map<String, dynamic> json) {
    return Doctor(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      specialty: json['specialty'] as String? ?? '',
      rating: (json['rating'] as num? ?? 0).toDouble(),
      reviewCount: (json['reviewCount'] as num? ?? 0).toInt(),
      experience: (json['experience'] as num? ?? 0).toInt(),
      price: (json['price'] as num? ?? 0).toInt(),
      avatar: json['avatar'] as String? ?? '',
      education: json['education'] as String? ?? '',
      description: json['description'] as String? ?? '',
      achievements: (json['achievements'] as List<dynamic>? ?? const [])
          .map((item) => item.toString())
          .toList(),
      todaySlots: (json['todaySlots'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Slot.fromJson)
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'specialty': specialty,
      'rating': rating,
      'reviewCount': reviewCount,
      'experience': experience,
      'price': price,
      'avatar': avatar,
      'education': education,
      'description': description,
      'achievements': achievements,
      'todaySlots': todaySlots.map((slot) => slot.toJson()).toList(),
    };
  }
}

class Review {
  const Review({
    required this.id,
    required this.patientName,
    required this.rating,
    required this.comment,
    required this.date,
  });

  final String id;
  final String patientName;
  final int rating;
  final String comment;
  final DateTime date;

  factory Review.fromJson(Map<String, dynamic> json) {
    return Review(
      id: json['id'] as String? ?? '',
      patientName: json['patientName'] as String? ?? '',
      rating: (json['rating'] as num? ?? 0).toInt(),
      comment: json['comment'] as String? ?? '',
      date: DateTime.parse(json['date'] as String),
    );
  }
}

class Pagination {
  const Pagination({
    required this.page,
    required this.total,
    required this.pages,
    required this.hasNext,
  });

  final int page;
  final int total;
  final int pages;
  final bool hasNext;

  factory Pagination.fromJson(Map<String, dynamic> json) {
    return Pagination(
      page: (json['page'] as num? ?? 1).toInt(),
      total: (json['total'] as num? ?? 0).toInt(),
      pages: (json['pages'] as num? ?? 1).toInt(),
      hasNext: json['hasNext'] as bool? ?? false,
    );
  }
}

class DoctorsPage {
  const DoctorsPage({required this.doctors, required this.pagination});

  final List<Doctor> doctors;
  final Pagination pagination;

  factory DoctorsPage.fromJson(Map<String, dynamic> json) {
    return DoctorsPage(
      doctors: (json['doctors'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Doctor.fromJson)
          .toList(),
      pagination: Pagination.fromJson(
        json['pagination'] as Map<String, dynamic>? ?? const {},
      ),
    );
  }
}

class ReviewsPage {
  const ReviewsPage({required this.reviews, required this.pagination});

  final List<Review> reviews;
  final Pagination pagination;

  factory ReviewsPage.fromJson(Map<String, dynamic> json) {
    return ReviewsPage(
      reviews: (json['reviews'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Review.fromJson)
          .toList(),
      pagination: Pagination.fromJson(
        json['pagination'] as Map<String, dynamic>? ?? const {},
      ),
    );
  }
}

class DoctorQuery {
  const DoctorQuery({
    this.page = 1,
    this.search = '',
    this.specialtyId,
    this.minRating,
    this.sortBy = 'rating',
    this.sortOrder = 'desc',
  });

  final int page;
  final String search;
  final String? specialtyId;
  final double? minRating;
  final String sortBy;
  final String sortOrder;

  DoctorQuery copyWith({
    int? page,
    String? search,
    String? specialtyId,
    bool clearSpecialty = false,
    double? minRating,
    bool clearMinRating = false,
    String? sortBy,
    String? sortOrder,
  }) {
    return DoctorQuery(
      page: page ?? this.page,
      search: search ?? this.search,
      specialtyId: clearSpecialty ? null : specialtyId ?? this.specialtyId,
      minRating: clearMinRating ? null : minRating ?? this.minRating,
      sortBy: sortBy ?? this.sortBy,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toQueryParameters() {
    return {
      'page': page,
      if (search.trim().isNotEmpty) 'search': search.trim(),
      if (specialtyId != null) 'specialty': specialtyId,
      if (minRating != null) 'minRating': minRating,
      'sortBy': sortBy,
      'sortOrder': sortOrder,
    };
  }
}

class AppointmentFormData {
  const AppointmentFormData({
    required this.scheduleSlotId,
    required this.complaints,
    required this.height,
    required this.weight,
    this.chronicDiseases,
    this.testResultsPath,
  });

  final String scheduleSlotId;
  final String complaints;
  final double height;
  final double weight;
  final String? chronicDiseases;
  final String? testResultsPath;
}

class AppointmentRecord {
  const AppointmentRecord({
    required this.id,
    required this.doctorId,
    required this.doctorName,
    required this.slotId,
    required this.startTime,
    required this.endTime,
    required this.complaints,
    required this.height,
    required this.weight,
    required this.createdAt,
    this.chronicDiseases,
  });

  final String id;
  final String doctorId;
  final String doctorName;
  final String slotId;
  final DateTime startTime;
  final DateTime endTime;
  final String complaints;
  final double height;
  final double weight;
  final DateTime createdAt;
  final String? chronicDiseases;

  factory AppointmentRecord.fromJson(Map<String, dynamic> json) {
    return AppointmentRecord(
      id: json['id'] as String? ?? '',
      doctorId: json['doctorId'] as String? ?? '',
      doctorName: json['doctorName'] as String? ?? '',
      slotId: json['slotId'] as String? ?? '',
      startTime: DateTime.parse(json['startTime'] as String),
      endTime: DateTime.parse(json['endTime'] as String),
      complaints: json['complaints'] as String? ?? '',
      height: (json['height'] as num? ?? 0).toDouble(),
      weight: (json['weight'] as num? ?? 0).toDouble(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      chronicDiseases: json['chronicDiseases'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'doctorId': doctorId,
      'doctorName': doctorName,
      'slotId': slotId,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime.toIso8601String(),
      'complaints': complaints,
      'height': height,
      'weight': weight,
      'createdAt': createdAt.toIso8601String(),
      if (chronicDiseases?.isNotEmpty ?? false)
        'chronicDiseases': chronicDiseases,
    };
  }
}
