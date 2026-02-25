/// Hospital data model and curated list of hospitals in Kerala with blood donation facilities.

class Hospital {
  final String name;
  final String city;
  final double latitude;
  final double longitude;

  const Hospital({
    required this.name,
    required this.city,
    required this.latitude,
    required this.longitude,
  });
}

/// Curated list of hospitals across Kerala with blood donation / blood bank facilities.
const List<Hospital> hospitalDatabase = [
  // Thiruvananthapuram
  Hospital(
    name: 'Government Medical College Hospital, Thiruvananthapuram',
    city: 'Thiruvananthapuram',
    latitude: 8.5209,
    longitude: 76.9366,
  ),
  Hospital(
    name: 'KIMS Hospital, Trivandrum',
    city: 'Thiruvananthapuram',
    latitude: 8.5340,
    longitude: 76.9030,
  ),
  Hospital(
    name: 'Sree Chitra Tirunal Institute for Medical Sciences',
    city: 'Thiruvananthapuram',
    latitude: 8.5227,
    longitude: 76.9410,
  ),
  Hospital(
    name: 'Aster MIMS, Thiruvananthapuram',
    city: 'Thiruvananthapuram',
    latitude: 8.5120,
    longitude: 76.9480,
  ),
  Hospital(
    name: 'Ananthapuri Hospital and Research Institute',
    city: 'Thiruvananthapuram',
    latitude: 8.5155,
    longitude: 76.9402,
  ),
  Hospital(
    name: 'Baby Memorial Hospital, Thiruvananthapuram',
    city: 'Thiruvananthapuram',
    latitude: 8.5200,
    longitude: 76.9345,
  ),
  Hospital(
    name: 'Capital Hospital, Thiruvananthapuram',
    city: 'Thiruvananthapuram',
    latitude: 8.5060,
    longitude: 76.9500,
  ),

  // Kochi / Ernakulam
  Hospital(
    name: 'Amrita Institute of Medical Sciences, Kochi',
    city: 'Kochi',
    latitude: 10.0273,
    longitude: 76.3088,
  ),
  Hospital(
    name: 'Aster Medcity, Kochi',
    city: 'Kochi',
    latitude: 9.9815,
    longitude: 76.3141,
  ),
  Hospital(
    name: 'Lakeshore Hospital, Kochi',
    city: 'Kochi',
    latitude: 9.9873,
    longitude: 76.3090,
  ),
  Hospital(
    name: 'Government Medical College Hospital, Ernakulam',
    city: 'Kochi',
    latitude: 9.9816,
    longitude: 76.2999,
  ),
  Hospital(
    name: 'Rajagiri Hospital, Aluva',
    city: 'Kochi',
    latitude: 10.1082,
    longitude: 76.3571,
  ),
  Hospital(
    name: 'VPS Lakeshore Hospital',
    city: 'Kochi',
    latitude: 9.9867,
    longitude: 76.3104,
  ),
  Hospital(
    name: 'KIMS Hospital, Ernakulam',
    city: 'Kochi',
    latitude: 10.0060,
    longitude: 76.2964,
  ),
  Hospital(
    name: 'Baby Memorial Hospital, Kochi',
    city: 'Kochi',
    latitude: 10.0170,
    longitude: 76.3001,
  ),
  Hospital(
    name: 'Medical Trust Hospital, Kochi',
    city: 'Kochi',
    latitude: 9.9745,
    longitude: 76.2955,
  ),

  // Kozhikode (Calicut)
  Hospital(
    name: 'Government Medical College Hospital, Kozhikode',
    city: 'Kozhikode',
    latitude: 11.2588,
    longitude: 75.7804,
  ),
  Hospital(
    name: 'Aster MIMS, Kozhikode',
    city: 'Kozhikode',
    latitude: 11.2440,
    longitude: 75.7924,
  ),
  Hospital(
    name: 'Baby Memorial Hospital, Kozhikode',
    city: 'Kozhikode',
    latitude: 11.2502,
    longitude: 75.7861,
  ),
  Hospital(
    name: 'Kozhikode District Hospital',
    city: 'Kozhikode',
    latitude: 11.2540,
    longitude: 75.7817,
  ),

  // Thrissur
  Hospital(
    name: 'Government Medical College Hospital, Thrissur',
    city: 'Thrissur',
    latitude: 10.5277,
    longitude: 76.2143,
  ),
  Hospital(
    name: 'Jubilee Mission Medical College, Thrissur',
    city: 'Thrissur',
    latitude: 10.5314,
    longitude: 76.2176,
  ),
  Hospital(
    name: 'Amala Institute of Medical Sciences, Thrissur',
    city: 'Thrissur',
    latitude: 10.5603,
    longitude: 76.2175,
  ),
  Hospital(
    name: 'Thrissur District Hospital',
    city: 'Thrissur',
    latitude: 10.5236,
    longitude: 76.2149,
  ),

  // Kollam
  Hospital(
    name: 'Government Medical College Hospital, Kollam',
    city: 'Kollam',
    latitude: 8.9014,
    longitude: 76.6022,
  ),
  Hospital(
    name: 'Travancore Medical College, Kollam',
    city: 'Kollam',
    latitude: 8.8872,
    longitude: 76.5830,
  ),
  Hospital(
    name: 'Aster MIMS, Kollam',
    city: 'Kollam',
    latitude: 8.9350,
    longitude: 76.6100,
  ),

  // Palakkad
  Hospital(
    name: 'Government Medical College, Palakkad',
    city: 'Palakkad',
    latitude: 10.7867,
    longitude: 76.6548,
  ),
  Hospital(
    name: 'District Hospital, Palakkad',
    city: 'Palakkad',
    latitude: 10.7720,
    longitude: 76.6449,
  ),
  Hospital(
    name: 'NIMS Medicity, Palakkad',
    city: 'Palakkad',
    latitude: 10.8010,
    longitude: 76.6577,
  ),

  // Malappuram
  Hospital(
    name: 'Government Medical College, Manjeri',
    city: 'Malappuram',
    latitude: 11.1200,
    longitude: 76.1219,
  ),
  Hospital(
    name: 'Aster MIMS, Malappuram',
    city: 'Malappuram',
    latitude: 11.0605,
    longitude: 76.0920,
  ),
  Hospital(
    name: 'District Hospital, Malappuram',
    city: 'Malappuram',
    latitude: 11.0655,
    longitude: 76.0680,
  ),

  // Kannur
  Hospital(
    name: 'Government Medical College, Kannur',
    city: 'Kannur',
    latitude: 11.8680,
    longitude: 75.3723,
  ),
  Hospital(
    name: 'Pariyaram Medical College, Kannur',
    city: 'Kannur',
    latitude: 11.9205,
    longitude: 75.3785,
  ),
  Hospital(
    name: 'District Hospital, Kannur',
    city: 'Kannur',
    latitude: 11.8682,
    longitude: 75.3741,
  ),

  // Kottayam
  Hospital(
    name: 'Government Medical College, Kottayam',
    city: 'Kottayam',
    latitude: 9.5788,
    longitude: 76.5302,
  ),
  Hospital(
    name: 'Pushpagiri Medical College Hospital, Tiruvalla',
    city: 'Kottayam',
    latitude: 9.3900,
    longitude: 76.5730,
  ),
  Hospital(
    name: 'Caritas Hospital, Kottayam',
    city: 'Kottayam',
    latitude: 9.5800,
    longitude: 76.5100,
  ),

  // Idukki
  Hospital(
    name: 'Government Medical College, Idukki',
    city: 'Idukki',
    latitude: 9.9190,
    longitude: 77.0650,
  ),
  Hospital(
    name: 'District Hospital, Kattappana',
    city: 'Idukki',
    latitude: 9.7530,
    longitude: 77.1100,
  ),

  // Alappuzha
  Hospital(
    name: 'Government Medical College, Alappuzha',
    city: 'Alappuzha',
    latitude: 9.4980,
    longitude: 76.3388,
  ),
  Hospital(
    name: 'District Hospital, Alappuzha',
    city: 'Alappuzha',
    latitude: 9.4900,
    longitude: 76.3250,
  ),

  // Wayanad
  Hospital(
    name: 'District Hospital, Kalpetta',
    city: 'Wayanad',
    latitude: 11.6083,
    longitude: 76.0838,
  ),
  Hospital(
    name: 'Government Medical College, Mananthavady',
    city: 'Wayanad',
    latitude: 11.8000,
    longitude: 76.0050,
  ),

  // Kasaragod
  Hospital(
    name: 'Government Medical College, Kasaragod',
    city: 'Kasaragod',
    latitude: 12.4996,
    longitude: 74.9908,
  ),
  Hospital(
    name: 'District Hospital, Kasaragod',
    city: 'Kasaragod',
    latitude: 12.5056,
    longitude: 74.9907,
  ),

  // Blood Banks – Kerala
  Hospital(
    name: 'Kerala State Blood Transfusion Council',
    city: 'Thiruvananthapuram',
    latitude: 8.5067,
    longitude: 76.9570,
  ),
  Hospital(
    name: 'Red Cross Blood Bank, Kochi',
    city: 'Kochi',
    latitude: 9.9632,
    longitude: 76.2784,
  ),
  Hospital(
    name: 'Red Cross Blood Bank, Kozhikode',
    city: 'Kozhikode',
    latitude: 11.2543,
    longitude: 75.7800,
  ),
  Hospital(
    name: 'Lifeline Blood Bank, Thrissur',
    city: 'Thrissur',
    latitude: 10.5230,
    longitude: 76.2140,
  ),
];
