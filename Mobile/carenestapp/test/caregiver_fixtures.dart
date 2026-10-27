const caregiverOptions = <String, dynamic>{
  'minimumRateVnd': 8000000,
  'maximumRateVnd': 50000000,
  'rateType': 0,
  'rateUnitLabel': 'VNĐ/tháng',
  'minimumAge': 18,
  'maximumExperience': 80,
  'maximumTravelDistance': 1000,
  'educationLevels': [
    {'value': 0, 'label': 'Trung học'},
    {'value': 1, 'label': 'Cao đẳng'},
  ],
  'proficiencyLevels': [
    {'value': 1, 'label': 'Cơ bản'},
    {'value': 2, 'label': 'Trung cấp'},
    {'value': 3, 'label': 'Nâng cao'},
  ],
};
const caregiverLocations = [
  {
    'name': 'Thành phố Hà Nội',
    'latitude': 21.0,
    'longitude': 105.0,
    'districts': [
      {'name': 'Quận Ba Đình', 'wards': []},
    ],
  },
];
const caregiverSkills = [
  {
    'skillId': '11111111-1111-1111-1111-111111111111',
    'skillName': 'Cham soc nguoi cao tuoi',
    'category': 'Care',
  },
];
Map<String, dynamic> caregiverProfile() => {
  'firstName': 'Nguyễn',
  'lastName': 'An',
  'roles': ['Caregiver'],
  'phoneNumber': '0912345678',
  'dateOfBirth': '1980-01-01',
  'gender': 0,
  'address': '12 Nguyễn Trãi',
  'city': 'Thành phố Hà Nội',
  'district': 'Quận Ba Đình',
  'ward': null,
  'bio': 'Có kinh nghiệm hỗ trợ người cao tuổi',
  'yearsOfExperience': 5,
  'educationLevel': 1,
  'expectedSalaryMin': 8000000,
  'expectedSalaryMax': 10000000,
  'maxTravelDistance': 10,
  'rateType': 0,
  'skills': [
    {'skillId': caregiverSkills.first['skillId'], 'proficiencyLevel': 3},
  ],
  'availabilities': [
    {'dayOfWeek': 0, 'timeSlot': 3, 'isAvailable': true},
  ],
};
