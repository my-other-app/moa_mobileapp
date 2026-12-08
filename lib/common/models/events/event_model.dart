import 'package:finnet/common/models/events/cohost_model.dart';
import 'package:finnet/common/models/events/event_page_model.dart';
import 'package:finnet/core/utils/hours.dart';
import 'package:finnet/features/profile/domain/entities/certificate.dart';
import 'package:finnet/features/profile/domain/entities/profile_entity.dart'
    as entity;
import 'package:finnet/features/topics/data/models/topic_model.dart';
import 'package:finnet/features/topics/domain/entities/topic.dart';
import 'package:finnet/core/utils/json_read.dart';

class EventInfo {
  final int id;
  final String name;
  final String slug;
  final Map<String, dynamic> poster;
  final DateTime eventDateTime;
  /// Hours, as a decimal (2.5 is two and a half hours).
  final double duration;
  final String locationName;
  final String locationLink;
  final bool hasFee;
  final int regFee;
  final bool hasPrize;
  final int prizeAmount;
  final bool isOnline;
  final DateTime regStartDate;

  /// When registration closes; null when the event has no deadline.
  final DateTime? regEndDate;
  final Club club;

  /// The clubs co-hosting the event with [club], its host, in the order
  /// they accepted (`cohosts`); empty when it has none, and from a server
  /// older than co-hosting.
  final List<EventCohost> cohosts;
  final Category category;
  final List<Interest> interests;

  /// The event's `topics`; null from a server that does not send them, when
  /// they are worked out from [interests] instead.
  final List<Topic>? topics;
  final List<AdditionalDetail> additionalDetails;
  final double rating;
  final int totalRating;
  final String about;
  final String contactPhone;
  final String contactEmail;
  final String url;

  // Registration/Attendance status fields
  final bool isRegistered;
  final bool isAttended;
  final String? ticketUrl;

  /// The certificate's public page (`certificate_url`), by its public id,
  /// once it is issued and not revoked; null otherwise. An event saved on
  /// the phone by an older build can hold an address by ticket id instead
  /// (see `certificateLocationFor`).
  final String? certificateUrl;

  /// The number printed on the certificate (`certificate_no`), with the
  /// same condition; null otherwise.
  final String? certificateNo;

  /// The organiser issued this person a certificate for the event and has
  /// not revoked it (`has_certificate`). Checking in is not enough: an
  /// event whose club issued none has none to show.
  final bool hasCertificate;

  /// The organiser issued one and then took it back
  /// (`certificate_revoked`): said differently from never having one.
  final bool certificateRevoked;

  final double? userRating;
  final int? userPosition;
  final String? positionLabel;
  final List<EventDownload> downloads;

  /// Null when the viewer isn't registered; true for a free registration or
  /// a paid one; false while a paid event's registration waits for payment.
  /// Also null from a server older than the field.
  final bool? isPaid;

  /// The organiser revoked this person's ticket (`ticket_revoked`); false
  /// when the server does not say.
  final bool ticketRevoked;

  /// The viewer's own registration (a UUID), for `POST /payments/orders`
  /// when it isn't paid yet. Null when not registered, or from an older
  /// server.
  final String? registrationId;

  /// The speakers, with their bios and links (`speakers`).
  final List<EventPerson> speakers;

  /// The organiser's guidelines and rules (`event_guidelines`).
  final String? guidelines;

  /// Registering asks for "I agree" to [guidelines] (`guidelines_agreement`,
  /// backend batch 4 item 7; false on a server without it).
  final bool guidelinesAgreement;

  /// Who to ask (`contact_name`); [contactEmail] and [contactPhone] are how.
  final String? contactName;

  /// The venue's point on the map, when it has one.
  final double? lat;
  final double? lng;

  /// The most places the event takes (`max_participants`); null for no
  /// limit.
  final int? maxParticipants;

  /// The person's own feedback survey link, once they have attended
  /// (`feedback_url`). Today's server doesn't send it: the link (with its
  /// key) goes out by email only.
  final String? feedbackUrl;

  EventInfo({
    required this.id,
    required this.name,
    required this.slug,
    required this.poster,
    required this.eventDateTime,
    required this.duration,
    required this.locationName,
    required this.locationLink,
    required this.hasFee,
    required this.regFee,
    required this.hasPrize,
    required this.prizeAmount,
    required this.isOnline,
    required this.regStartDate,
    this.regEndDate,
    required this.club,
    this.cohosts = const [],
    required this.category,
    required this.interests,
    this.topics,
    required this.additionalDetails,
    required this.rating,
    required this.totalRating,
    required this.about,
    required this.contactPhone,
    required this.contactEmail,
    required this.url,
    this.isRegistered = false,
    this.isAttended = false,
    this.ticketUrl,
    this.certificateUrl,
    this.certificateNo,
    this.hasCertificate = false,
    this.certificateRevoked = false,
    this.userRating,
    this.userPosition,
    this.positionLabel,
    this.downloads = const [],
    this.isPaid,
    this.ticketRevoked = false,
    this.registrationId,
    this.speakers = const [],
    this.guidelines,
    this.guidelinesAgreement = false,
    this.contactName,
    this.lat,
    this.lng,
    this.maxParticipants,
    this.feedbackUrl,
  });

  /// [contactName], [contactEmail] and [contactPhone] together.
  EventContact get contact => EventContact(
        name: contactName,
        email: contactEmail.trim().isEmpty ? null : contactEmail.trim(),
        phone: contactPhone.trim().isEmpty ? null : contactPhone.trim(),
      );

  factory EventInfo.fromJson(Map<String, dynamic> json) {
    return EventInfo(
      id: jsonInt(json['id']) ?? 0,
      name: jsonString(json['name']) ?? '',
      slug: jsonString(json['slug']) ?? '',
      // The S3 dict; an older row's bare URL is kept as its original.
      poster: jsonObject(json['poster']) ??
          (jsonString(json['poster'])?.trim().isNotEmpty ?? false
              ? <String, dynamic>{'original': jsonString(json['poster'])!.trim()}
              : <String, dynamic>{}),
      // In the phone's time (jsonDate). Read as it came, it was UTC, and
      // "Time of Event" said 3:30 AM for an event at 9 AM IST.
      eventDateTime: jsonDate(json['event_datetime']) ?? DateTime.now(),
      duration: jsonDouble(json['duration']) ?? 0,
      locationName: jsonString(json['location_name']) ?? '',
      locationLink: jsonString(json['location_link']) ?? '',
      hasFee: jsonBool(json['has_fee']) ?? false,
      regFee: jsonInt(json['reg_fee']) ?? 0,
      hasPrize: jsonBool(json['has_prize']) ?? false,
      prizeAmount: jsonInt(json['prize_amount']) ?? 0,
      isOnline: jsonBool(json['is_online']) ?? false,
      regStartDate: jsonDate(json['reg_startdate']) ?? DateTime.now(),
      // Optional on the server. Read as "now" when missing, it closed
      // registration for every event without a deadline.
      regEndDate: jsonDate(json['reg_enddate']),
      club: Club.fromJson(jsonObject(json['club']) ?? const <String, dynamic>{}),
      cohosts: EventCohost.listFrom(json['cohosts'],
          hostId: jsonInt(jsonObject(json['club'])?['id'])),
      category:
          Category.fromJson(jsonObject(json['category']) ?? const <String, dynamic>{}),
      interests: jsonObjects(json['interests']).map(Interest.fromJson).toList(),
      topics: TopicModel.declaredIn(json),
      additionalDetails: jsonObjects(json['additional_details'])
          .map(AdditionalDetail.fromJson)
          .toList(),
      // The server sends a float (app/api/events/schemas.py). Reading it
      // as an int silently truncated 4.5 to 4, so half a star went missing
      // before anything got as far as drawing it.
      rating: jsonDouble(json['rating']) ?? 0,
      totalRating: jsonInt(json['total_rating']) ?? 0,
      about: jsonString(json['about']) ?? '',
      contactPhone: jsonString(json['contact_phone']) ?? '',
      contactEmail: jsonString(json['contact_email']) ?? '',
      url: jsonString(json['url']) ?? '',
      // New registration/attendance fields
      isRegistered: jsonBool(json['is_registered']) ?? false,
      isAttended: jsonBool(json['is_attended']) ?? false,
      ticketUrl: jsonString(json['ticket_url']),
      certificateUrl: jsonString(json['certificate_url']),
      certificateNo: Certificate.numberFrom(json),
      // The one answer to "is there a certificate", shared with My
      // certificates and the lists' cards.
      hasCertificate: Certificate.holdsCertificate(json),
      certificateRevoked: Certificate.wasRevoked(json),
      userRating: jsonDouble(json['user_rating']),
      userPosition: jsonInt(json['user_position']),
      positionLabel: jsonString(json['position_label']),
      downloads:
          jsonObjects(json['downloads']).map(EventDownload.fromJson).toList(),
      isPaid: jsonBool(json['is_paid']),
      ticketRevoked: jsonBool(json['ticket_revoked']) == true,
      registrationId: _id(json['registration_id']),
      speakers: EventPerson.speakersFrom(json['speakers']),
      guidelines: _words(json['event_guidelines']),
      guidelinesAgreement: json['guidelines_agreement'] == true,
      contactName: _words(json['contact_name']),
      lat: _point(json['lat'], json['lng'])?.$1,
      lng: _point(json['lat'], json['lng'])?.$2,
      maxParticipants: _limit(json['max_participants']),
      feedbackUrl: _words(json['feedback_url']) ?? _words(json['survey_url']),
    );
  }

  /// Text with something in it, or null.
  static String? _words(Object? value) {
    final s = jsonString(value)?.trim();
    return s == null || s.isEmpty ? null : s;
  }

  /// A place on the map; null for none, or for 0,0 (nobody picked one).
  static (double, double)? _point(Object? lat, Object? lng) {
    final a = jsonDouble(lat);
    final b = jsonDouble(lng);
    if (a == null || b == null || (a == 0 && b == 0)) return null;
    if (a.abs() > 90 || b.abs() > 180) return null;
    return (a, b);
  }

  /// A limit greater than nought, or null for none.
  static int? _limit(Object? value) {
    final n = jsonInt(value);
    return n != null && n > 0 ? n : null;
  }

  /// A registration id as text: the server sends a UUID string.
  static String? _id(Object? value) {
    if (value is String) return value.trim().isEmpty ? null : value.trim();
    if (value is num) return value.toString();
    return null;
  }

  /// Check if the event has ended
  bool get isEventEnded =>
      eventDateTime.add(hoursToDuration(duration)).isBefore(DateTime.now());
}

class EventDownload {
  final String name;
  final String url;

  EventDownload({required this.name, required this.url});

  factory EventDownload.fromJson(Map<String, dynamic> json) {
    return EventDownload(
      name: jsonString(json['name']) ?? '',
      url: jsonString(json['url']) ?? '',
    );
  }
}

class Club {
  final int id;
  final String name;
  final String slug;
  final Map<String, dynamic> logo;

  /// Whether the registration form offers "Get updates from `<club>` on
  /// WhatsApp" (`whatsapp_updates`): the club can broadcast from its own
  /// number. False from a server that does not say.
  final bool whatsappUpdates;

  Club({
    required this.id,
    required this.name,
    required this.slug,
    required this.logo,
    this.whatsappUpdates = false,
  });

  factory Club.fromJson(Map<String, dynamic> json) {
    final logo = json['logo'];
    return Club(
      id: jsonInt(json['id']) ?? 0,
      name: jsonText(json['name']),
      slug: jsonText(json['slug']),
      // The S3 dict. An older row's bare URL is kept as its thumbnail, and a
      // club that never uploaded a logo (null) has none -- reading either as
      // a map threw and took the event page down.
      logo: logo is Map<String, dynamic>
          ? logo
          : logo is String && logo.trim().isNotEmpty
              ? <String, dynamic>{'thumbnail': logo.trim()}
              : <String, dynamic>{},
      whatsappUpdates: json['whatsapp_updates'] == true,
    );
  }
}

class Category {
  final int id;
  final String name;
  final String icon;
  final String iconType;

  Category({
    required this.id,
    required this.name,
    required this.icon,
    required this.iconType,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: jsonInt(json['id']) ?? 0,
      name: jsonText(json['name']),
      icon: jsonText(json['icon']),
      iconType: jsonText(json['icon_type']),
    );
  }
}

class Interest {
  final int id;
  final String name;
  final String icon;
  final String iconType;

  /// Its topic; null from a server that does not say.
  final int? categoryId;

  Interest({
    required this.id,
    required this.name,
    required this.icon,
    required this.iconType,
    this.categoryId,
  });

  factory Interest.fromJson(Map<String, dynamic> json) {
    return Interest(
      id: jsonInt(json['id']) ?? 0,
      name: jsonString(json['name']) ?? '',
      icon: jsonString(json['icon']) ?? '',
      iconType: jsonString(json['icon_type']) ?? '',
      categoryId: jsonInt(json['category_id']),
    );
  }

  entity.Interest toEntity() => entity.Interest(
        id: id,
        name: name,
        icon: icon.isEmpty ? null : icon,
        iconType: iconType.isEmpty ? null : iconType,
        categoryId: categoryId,
      );
}

/// When a question is shown: the answer to an earlier choice question
/// ([key]) is one of [anyOf] -- for a checkbox question, any one of the
/// boxes ticked is (conditional-questions-contract.md §2).
class QuestionCondition {
  /// The parent question's `key`.
  final String key;

  /// The parent's answers that reveal the question.
  final List<String> anyOf;

  const QuestionCondition({required this.key, required this.anyOf});

  /// `show_if`, or null when there is none (the question is always shown)
  /// or it names no question.
  static QuestionCondition? fromJson(Object? json) {
    final map = jsonObject(json);
    if (map == null) return null;
    final key = jsonText(map['key']).trim();
    if (key.isEmpty) return null;
    final values = map['any_of'];
    return QuestionCondition(
      key: key,
      anyOf: values is List
          ? [
              for (final value in values)
                if (value != null) '$value'
            ]
          : const <String>[],
    );
  }
}

class AdditionalDetail {
  final String key;
  final String label;
  final String fieldType;

  /// `required` as the server sends it. For a conditional question the
  /// server always sends false -- an app older than conditions shows every
  /// question, and must never be stopped by one that doesn't apply -- and
  /// what the club set is in [requiredWhenShown]. Ask [requiredIfShown].
  final bool requiredField;
  final List<String> options;

  /// `show_if`: when the question is shown. Null: always.
  final QuestionCondition? showIf;

  /// `required_when_shown`: what the club set, sent only with [showIf].
  final bool? requiredWhenShown;

  AdditionalDetail({
    required this.key,
    required this.label,
    required this.fieldType,
    required this.requiredField,
    required this.options,
    this.showIf,
    this.requiredWhenShown,
  });

  /// Whether the question must be answered while it is shown: for a
  /// conditional question `required_when_shown`, otherwise `required`.
  bool get requiredIfShown =>
      showIf != null ? (requiredWhenShown ?? requiredField) : requiredField;

  factory AdditionalDetail.fromJson(Map<String, dynamic> json) {
    return AdditionalDetail(
      key: jsonText(json['key']),
      label: jsonText(json['label']),
      fieldType: jsonText(json['field_type']),
      // The server's default, and the website's reading: a question that
      // doesn't say is required.
      requiredField: jsonBool(json['required']) ?? true,
      options: json['options'] is List
          ? [for (final option in json['options'] as List) '$option']
          : const <String>[],
      showIf: QuestionCondition.fromJson(json['show_if']),
      requiredWhenShown: jsonBool(json['required_when_shown']),
    );
  }
}
