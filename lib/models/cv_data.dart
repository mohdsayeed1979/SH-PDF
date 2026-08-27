import 'dart:convert';

/// Structured CV content, persisted locally as JSON (spec §21).
class CvData {
  CvData({
    this.fullName = '',
    this.headline = '',
    this.email = '',
    this.phone = '',
    this.location = '',
    this.website = '',
    this.summary = '',
    this.experience = const [],
    this.education = const [],
    this.skills = const [],
    this.languages = const [],
    this.certifications = const [],
    this.projects = const [],
    this.references = const [],
  });

  String fullName;
  String headline;
  String email;
  String phone;
  String location;
  String website;
  String summary;
  List<CvExperience> experience;
  List<CvEducation> education;
  List<String> skills;
  List<String> languages;
  List<String> certifications;
  List<CvProject> projects;
  List<String> references;

  bool get isEmpty =>
      fullName.isEmpty &&
      summary.isEmpty &&
      experience.isEmpty &&
      education.isEmpty &&
      skills.isEmpty;

  Map<String, dynamic> toJson() => {
    'fullName': fullName,
    'headline': headline,
    'email': email,
    'phone': phone,
    'location': location,
    'website': website,
    'summary': summary,
    'experience': experience.map((e) => e.toJson()).toList(),
    'education': education.map((e) => e.toJson()).toList(),
    'skills': skills,
    'languages': languages,
    'certifications': certifications,
    'projects': projects.map((e) => e.toJson()).toList(),
    'references': references,
  };

  factory CvData.fromJson(Map<String, dynamic> json) => CvData(
    fullName: json['fullName'] ?? '',
    headline: json['headline'] ?? '',
    email: json['email'] ?? '',
    phone: json['phone'] ?? '',
    location: json['location'] ?? '',
    website: json['website'] ?? '',
    summary: json['summary'] ?? '',
    experience: _list(json['experience'], CvExperience.fromJson),
    education: _list(json['education'], CvEducation.fromJson),
    skills: _strings(json['skills']),
    languages: _strings(json['languages']),
    certifications: _strings(json['certifications']),
    projects: _list(json['projects'], CvProject.fromJson),
    references: _strings(json['references']),
  );

  String encode() => jsonEncode(toJson());
  factory CvData.decode(String source) =>
      CvData.fromJson(jsonDecode(source) as Map<String, dynamic>);

  CvData clone() => CvData.fromJson(jsonDecode(encode()));

  static List<T> _list<T>(dynamic raw, T Function(Map<String, dynamic>) f) {
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((e) => f(Map<String, dynamic>.from(e)))
        .toList();
  }

  static List<String> _strings(dynamic raw) =>
      raw is List ? raw.map((e) => e.toString()).toList() : <String>[];
}

class CvExperience {
  CvExperience({
    this.role = '',
    this.company = '',
    this.period = '',
    this.details = '',
  });

  String role;
  String company;
  String period;
  String details;

  Map<String, dynamic> toJson() => {
    'role': role,
    'company': company,
    'period': period,
    'details': details,
  };

  factory CvExperience.fromJson(Map<String, dynamic> j) => CvExperience(
    role: j['role'] ?? '',
    company: j['company'] ?? '',
    period: j['period'] ?? '',
    details: j['details'] ?? '',
  );
}

class CvEducation {
  CvEducation({
    this.qualification = '',
    this.institution = '',
    this.period = '',
    this.details = '',
  });

  String qualification;
  String institution;
  String period;
  String details;

  Map<String, dynamic> toJson() => {
    'qualification': qualification,
    'institution': institution,
    'period': period,
    'details': details,
  };

  factory CvEducation.fromJson(Map<String, dynamic> j) => CvEducation(
    qualification: j['qualification'] ?? '',
    institution: j['institution'] ?? '',
    period: j['period'] ?? '',
    details: j['details'] ?? '',
  );
}

class CvProject {
  CvProject({this.name = '', this.description = '', this.link = ''});

  String name;
  String description;
  String link;

  Map<String, dynamic> toJson() => {
    'name': name,
    'description': description,
    'link': link,
  };

  factory CvProject.fromJson(Map<String, dynamic> j) => CvProject(
    name: j['name'] ?? '',
    description: j['description'] ?? '',
    link: j['link'] ?? '',
  );
}
