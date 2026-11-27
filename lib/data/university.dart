// Helmand University — faculties and departments, for the
// registration form and for department groups (Phase 4).
// Names exactly as in the library app (verified against
// helu.edu.af, 1404 catalogs). Computer Science has no published
// curriculum yet — its departments are listed, semesters stay empty
// in the library app, and groups for them are created empty.

class University {
  static const List<String> facultiesPs = [
    'کرهڼه',
    'ښوونه او روزنه',
    'انجینري',
    'وترنري علوم',
    'اقتصاد',
    'شرعیات',
    'کمپیوټر ساینس',
  ];

  static const Map<String, List<String>> departmentsPs = {
    'کرهڼه': [
      'کرنیز اقتصاد او ترویج',
      'اګرانومي',
      'هارټیکلچر',
      'حیواني علومو',
    ],
    'ښوونه او روزنه': [
      'ریاضي',
      'بیولوژي',
      'پښتو ژبه او ادبیات',
      'فزیک',
      'کیمیا',
      'انګلیسي ژبه او ادبیات',
    ],
    'انجینري': [
      'د اوبو زیرمو او چاپېریال ساتنه',
      'سیول',
      'برق',
    ],
    'وترنري علوم': [
      'عمومی وترنری',
    ],
    'اقتصاد': [
      'مالي او بانکي',
      'اداره او تجارت',
    ],
    'شرعیات': [
      'اسلامي تعلیمات',
      'فقه او قانون',
      'اسلامي ثقافت',
    ],
    'کمپیوټر ساینس': [
      'معلوماتي سیستمونه',
      'معلوماتي ټکنالوژي',
    ],
  };

  static const List<String> facultiesEn = [
    'Agriculture',
    'Education',
    'Engineering',
    'Veterinary Sciences',
    'Economics',
    'Shariah',
    'Computer Science',
  ];

  static const Map<String, List<String>> departmentsEn = {
    'Agriculture': [
      'Agricultural Economics & Extension',
      'Agronomy',
      'Horticulture',
      'Animal Sciences',
    ],
    'Education': [
      'Mathematics',
      'Biology',
      'Pashto Language & Literature',
      'Physics',
      'Chemistry',
      'English Language & Literature',
    ],
    'Engineering': [
      'Water Resources & Environment Protection',
      'Civil',
      'Electricity',
    ],
    'Veterinary Sciences': [
      'General Veterinary',
    ],
    'Economics': [
      'Finance & Banking',
      'Administration & Business',
    ],
    'Shariah': [
      'Islamic Teachings',
      'Fiqh & Law',
      'Islamic Culture',
    ],
    'Computer Science': [
      'Information Systems',
      'Information Technology',
    ],
  };
}
