class Event {
  final int id;
  final String title;
  final String description;
  final String location;
  final String date;
  final String timeStart;
  final String? timeEnd;
  final String category;
  final String status;
  final int capacity;
  final int rsvpCount;
  final int seatsAvailable;
  final bool isFull;
  final bool isFree;
  final String? contactEmail;
  final String? registrationDeadline;
  final Map<String, dynamic>? organizer;

  const Event({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.date,
    required this.timeStart,
    this.timeEnd,
    required this.category,
    this.status = 'upcoming',
    required this.capacity,
    required this.rsvpCount,
    required this.seatsAvailable,
    required this.isFull,
    required this.isFree,
    this.contactEmail,
    this.registrationDeadline,
    this.organizer,
  });

  factory Event.fromJson(Map<String, dynamic> json) => Event(
        id: json["id"] as int,
        title: json["title"] as String,
        description: json["description"] as String,
        location: json["location"] as String,
        date: (json["date"] ?? json["event_date"] ?? "").toString(),
        timeStart: json["time_start"] as String,
        timeEnd: json["time_end"] as String?,
        category: json["category"] as String,
        status: json["status"] as String? ?? "upcoming",
        capacity: json["capacity"] as int,
        rsvpCount: json["rsvp_count"] as int? ?? 0,
        seatsAvailable: json["seats_available"] as int? ?? 0,
        isFull: json["is_full"] as bool? ?? false,
        isFree: json["is_free"] as bool? ?? true,
        contactEmail: json["contact_email"] as String?,
        registrationDeadline: json["registration_deadline"] as String?,
        organizer: json["organizer"] as Map<String, dynamic>?,
      );
}
