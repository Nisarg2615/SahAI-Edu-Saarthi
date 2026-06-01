class AppTranslations {
  static const Map<String, Map<String, String>> _translations = {
    'en': {
      'app_title': 'EduSaarthi AI',
      'tagline': 'Every Learner. Every Step.',
      'phone_label': 'Phone Number/School Code',
      'pin_label': 'PIN',
      'login_btn': 'Login',
      'dashboard_title': 'Class 5A - EduSaarthi',
      'at_risk_students': 'At-Risk Students',
      'mark_attendance': 'Mark Attendance',
      'add_assessment': 'Add Assessment',
      'invalid_login': 'Invalid phone number or PIN.',
      'syncing': 'Starting manual sync...',
      'attendance_today': 'Attendance Today',
      'submit': 'Submit',
    },
    'hi': {
      'app_title': 'एडूसारथी एआई',
      'tagline': 'हर छात्र। हर कदम।',
      'phone_label': 'फोन नंबर / स्कूल कोड',
      'pin_label': 'पिन (PIN)',
      'login_btn': 'लॉग इन करें',
      'dashboard_title': 'कक्षा 5A - एडूसारथी',
      'at_risk_students': 'जोखिम वाले छात्र',
      'mark_attendance': 'हाजिरी लगाएँ',
      'add_assessment': 'मूल्यांकन जोड़ें',
      'invalid_login': 'अमान्य फोन नंबर या पिन।',
      'syncing': 'मैन्युअल सिंक शुरू हो रहा है...',
      'attendance_today': 'आज की उपस्थिति',
      'submit': 'जमा करें',
    }
  };

  static String get(String key, String langCode) {
    return _translations[langCode]?[key] ?? key;
  }
}
