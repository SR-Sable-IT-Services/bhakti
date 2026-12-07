/// A city for which Panchang is available. Keep in sync with
/// `backend/panchang/locations.json` (checked by a test).
class City {
  const City(this.key, this.mr, this.en);

  final String key;
  final String mr;
  final String en;

  String name(String lang) => lang == 'mr' ? mr : en;
}

const defaultCityKey = 'pune';

const cities = <City>[
  City('pune', 'पुणे', 'Pune'),
  City('mumbai', 'मुंबई', 'Mumbai'),
  City('thane', 'ठाणे', 'Thane'),
  City('nashik', 'नाशिक', 'Nashik'),
  City('nagpur', 'नागपूर', 'Nagpur'),
  City(
    'chhatrapati-sambhajinagar',
    'छत्रपती संभाजीनगर',
    'Chhatrapati Sambhajinagar',
  ),
  City('kolhapur', 'कोल्हापूर', 'Kolhapur'),
  City('solapur', 'सोलापूर', 'Solapur'),
  City('satara', 'सातारा', 'Satara'),
  City('sangli', 'सांगली', 'Sangli'),
  City('amravati', 'अमरावती', 'Amravati'),
  City('delhi', 'दिल्ली', 'Delhi'),
  City('bengaluru', 'बेंगळुरू', 'Bengaluru'),
  City('hyderabad', 'हैदराबाद', 'Hyderabad'),
  City('ahmedabad', 'अहमदाबाद', 'Ahmedabad'),
  City('indore', 'इंदूर', 'Indore'),
  City('kolkata', 'कोलकाता', 'Kolkata'),
  City('chennai', 'चेन्नई', 'Chennai'),
];

City cityByKey(String key) =>
    cities.firstWhere((c) => c.key == key, orElse: () => cities.first);
