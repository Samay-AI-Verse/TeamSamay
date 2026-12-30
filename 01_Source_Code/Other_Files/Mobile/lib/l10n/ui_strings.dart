class AppStrings {
  static const List<String> talukas = [
    'Nanded',
    'Ardhapur',
    'Mudkhed',
    'Bhokar',
    'Biloli',
    'Degloor',
    'Kandhar',
    'Loha',
    'Naigaon',
    'Hadgaon',
    'Kinwat',
    'Mahur',
    'Dharmabad',
    'Umri',
    'Himayatnagar',
    'Mukhed',
  ];

  static Map<String, String> labels(String lang) {
    switch (lang) {
      case 'mr':
        return const {
          'appTitle': 'समाधान सेतु नागरिक',
          'myTickets': 'माझ्या तक्रारी',
          'newComplaint': 'तक्रार नोंदवा',
          'describeHint': 'तुमची तक्रार मराठी, हिंदी किंवा इंग्रजीमध्ये लिहा किंवा बोला...',
          'analyzeBtn': 'मसुदा तपासा (AI)',
          'confirmTitle': 'नागरिक पुष्टी तपासणी',
          'submitFinal': 'पुष्टी करून तक्रार पाठवा',
          'recordStart': 'आवाज रेकॉर्ड करा',
          'recordStop': 'रेकॉर्डिंग थांबवा',
          'noTickets': 'अद्याप कोणतीही तक्रार नोंदवलेली नाही.',
        };
      case 'hi':
        return const {
          'appTitle': 'समाधान सेतु नागरिक',
          'myTickets': 'मेरी शिकायतें',
          'newComplaint': 'शिकायत दर्ज करें',
          'describeHint': 'अपनी शिकायत मराठी, हिंदी या अंग्रेज़ी में लिखें या बोलें...',
          'analyzeBtn': 'ड्राफ्ट जांचें (AI)',
          'confirmTitle': 'नागरिक पुष्टि जांच',
          'submitFinal': 'पुष्टि करें और भेजें',
          'recordStart': 'आवाज़ रिकॉर्ड करें',
          'recordStop': 'रिकॉर्डिंग रोकें',
          'noTickets': 'अभी तक कोई शिकायत दर्ज नहीं हुई है।',
        };
      default:
        return const {
          'appTitle': 'JanSparsh Citizen',
          'myTickets': 'My Tickets',
          'newComplaint': 'New Complaint',
          'describeHint': 'Type or record your grievance in Marathi, Hindi, or English...',
          'analyzeBtn': 'Analyze & Review Draft',
          'confirmTitle': 'Citizen Confirmation Gate',
          'submitFinal': 'Confirm & Submit Grievance',
          'recordStart': 'Record Voice',
          'recordStop': 'Stop Recording',
          'noTickets': 'No grievances submitted yet.',
        };
    }
  }
}
