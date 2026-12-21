import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'event_model.dart';
import '../ai_suggestions/events_csv.dart';
import '../services/cloudinary_service.dart';
import 'package:dropdown_search/dropdown_search.dart';

class AddEventPage extends StatefulWidget {
  final List<Event> allEvents; // ⬅️ Pass in-memory event list

  const AddEventPage({super.key, required this.allEvents});

  @override
  State<AddEventPage> createState() => _AddEventPageState();
}

class _AddEventPageState extends State<AddEventPage> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _shortDescController = TextEditingController();
  final _maxParticipantsController = TextEditingController();
  final _donationGoalController = TextEditingController();
  final _bitPhoneNumberController = TextEditingController();

  DateTime? _selectedDateTime;
  String? _selectedCategory;
  String? _selectedCharity;
  String? _selectedCity;

  File? _pickedImage;
  bool _isLoading = false;

  final List<String> _categories = [
    'Animals',
    'Board Games',
    'Coding',
    'Comics',
    'Cooking',
    'Crafts',
    'Dance',
    'Design',
    'Fashion',
    'Film',
    'Fitness',
    'Food',
    'Gaming',
    'Health',
    'History',
    'Languages',
    'Meditation',
    'Music',
    'Nature',
    'Painting',
    'Photography',
    'Science',
    'Sports',
    'Storytelling',
    'Sustainability',
    'Technology',
    'Theater',
    'Travel',
    'Volunteering',
    'Writing',
  ];

  final List<String> _charities = [
    'Animal Rescue',
    'Environmental Protection',
    'Children\'s Education',
    'Health and Wellness',
    'Community Development',
    'Disaster Relief',
    'Human Rights',
    'Elderly Care',
  ];

  final List<String> israelCities = [
    'Jerusalem',
    'Tel Aviv',
    'Haifa',
    'Rishon LeZion',
    'Petah Tikva',
    'Ashdod',
    'Netanya',
    'Beersheba',
    'Bnei Brak',
    'Holon',
    'Ramat Gan',
    'Ashkelon',
    'Rehovot',
    'Bat Yam',
    'Herzliya',
    'Kfar Saba',
    'Hadera',
    'Modi\'in-Maccabim-Re\'ut',
    'Lod',
    'Nazareth',
    'Ramla',
    'Ra\'anana',
    'Givatayim',
    'Nahariya',
    'Acre',
    'Eilat',
    'Tiberias',
    'Sakhnin',
    'Umm al-Fahm',
    'Kiryat Ata',
    'Kiryat Gat',
    'Kiryat Motzkin',
    'Kiryat Yam',
    'Kiryat Bialik',
    'Kiryat Ono',
    'Yavne',
    'Or Yehuda',
    'Dimona',
    'Tira',
    'Sderot',
    'Ma\'alot-Tarshiha',
    'Migdal HaEmek',
    'Arad',
    'Tayibe',
    'Tamra',
    'Netivot',
    'Karmiel',
    'Yokneam Illit',
    'Zefat',
    'Beit Shemesh',
    'Beit She\'an',
    // Add more cities and villages below
    'Jisr az-Zarqa',
    'Daliyat al-Karmel',
    'Kafr Qasim',
    'Kafr Kanna',
    'Kafr Manda',
    'Kafr Yasif',
    'Majd al-Krum',
    'Maghar',
    'Deir Hanna',
    'Iksal',
    'Bu’eine Nujeidat',
    'Reineh',
    'Sajur',
    'Tur’an',
    'Yarka',
    'Abu Ghosh',
    'Mevaseret Zion',
    'Shoham',
    'Even Yehuda',
    'Gedera',
    'Mazkeret Batya',
    'Zikhron Ya’akov',
    'Pardes Hanna-Karkur',
    'Gan Yavne',
    'Lehavim',
    'Omer',
    'Metula',
    'Katzrin',
    // ...and so on
  ];

  Future<void> _pickImage() async {
    final pickedFile = await ImagePicker().pickImage(
      source: ImageSource.gallery,
    );
    if (pickedFile != null) {
      setState(() {
        _pickedImage = File(pickedFile.path);
      });
    }
  }

  Future<String?> _uploadImage(File image) async {
    final cloudinary = CloudinaryService();
    return await cloudinary.uploadImage(image);
  }

  Future<void> _pickDateTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );
    if (pickedDate == null) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (pickedTime == null) return;

    setState(() {
      _selectedDateTime = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() ||
        _selectedDateTime == null ||
        _selectedCategory == null ||
        _selectedCharity == null ||
        _selectedCity == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please fill all fields.')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      String imageUrl = '';
      if (_pickedImage != null) {
        imageUrl = await _uploadImage(_pickedImage!) ?? '';
      }

      final maxParticipants =
          int.tryParse(_maxParticipantsController.text) ?? 0;
      final donationGoal = double.tryParse(_donationGoalController.text) ?? 0.0;

      final user = FirebaseAuth.instance.currentUser!;
      final docRef = await FirebaseFirestore.instance.collection('events').add({
        'title': _titleController.text,
        'description': _descController.text,
        'shortDescription': _shortDescController.text,
        'dateTime': Timestamp.fromDate(_selectedDateTime!),
        'location': _selectedCity!,
        'category': _selectedCategory!,
        'imageUrl': imageUrl,
        'charityId': _selectedCharity!,
        'maxParticipants': maxParticipants,
        'currentParticipants': 0,
        'donationGoal': donationGoal,
        'currentDonations': 0.0,
        'creatorId': user.uid,
        'isLive': false,
        'isEnded': false,
        'bitPhoneNumber': _bitPhoneNumberController.text,

      });

      // ⬇️ Create local Event object with the new ID
      final newEvent = Event(
        id: docRef.id,
        title: _titleController.text,
        description: _descController.text,
        shortDescription: _shortDescController.text,
        dateTime: _selectedDateTime!,
        location: _selectedCity!,
        category: _selectedCategory!,
        imageUrl: imageUrl,
        charityId: _selectedCharity!,
        maxParticipants: maxParticipants,
        currentParticipants: 0,
        donationGoal: donationGoal,
        currentDonations: 0.0,
        creatorId: user.uid,
        isLive: false,
        isEnded: false,
      );

      // ⬇️ Add to in-memory list and export
      widget.allEvents.add(newEvent);
      await EventCSVExporter.exportFromList(widget.allEvents);

      if (mounted) Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create New Event')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              GestureDetector(
                onTap: _pickImage,
                child: CircleAvatar(
                  radius: 50,
                  backgroundImage:
                      _pickedImage != null ? FileImage(_pickedImage!) : null,
                  child:
                      _pickedImage == null
                          ? const Icon(Icons.camera_alt, size: 40)
                          : null,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Title'),
                validator:
                    (val) => val == null || val.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _shortDescController,
                decoration: const InputDecoration(
                  labelText: 'Short Description',
                ),
                maxLength: 100,
                validator:
                    (val) => val == null || val.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Full Description',
                ),
                validator:
                    (val) => val == null || val.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              DropdownSearch<String>(
                items: israelCities,
                selectedItem: _selectedCity,
                dropdownDecoratorProps: const DropDownDecoratorProps(
                  dropdownSearchDecoration: InputDecoration(
                    labelText: 'Location',
                    hintText: 'Search or select city',
                    border: OutlineInputBorder(),
                  ),
                ),
                popupProps: const PopupProps.menu(
                  showSearchBox: true,
                  searchFieldProps: TextFieldProps(
                    decoration: InputDecoration(
                      hintText: 'Search city...',
                    ),
                  ),
                ),
                filterFn: (city, filter) {
                  // This will update the list as you type
                  return city.toLowerCase().contains(filter.toLowerCase());
                },
                onChanged: (val) => setState(() => _selectedCity = val),
                validator: (val) => val == null || val.isEmpty ? 'Please select a city' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                hint: const Text('Select Category'),
                items:
                    _categories
                        .map(
                          (cat) =>
                              DropdownMenuItem(value: cat, child: Text(cat)),
                        )
                        .toList(),
                onChanged: (val) => setState(() => _selectedCategory = val),
                validator:
                    (val) => val == null ? 'Please select a category' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedCharity,
                hint: const Text('Select Charity'),
                items:
                    _charities
                        .map(
                          (charity) => DropdownMenuItem(
                            value: charity,
                            child: Text(charity),
                          ),
                        )
                        .toList(),
                onChanged: (val) => setState(() => _selectedCharity = val),
                validator:
                    (val) => val == null ? 'Please select a charity' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _maxParticipantsController,
                decoration: const InputDecoration(
                  labelText: 'Max Participants',
                ),
                keyboardType: TextInputType.number,
                validator: (val) {
                  if (val == null || val.isEmpty) return 'Required';
                  final number = int.tryParse(val);
                  if (number == null || number <= 0)
                    return 'Must be a positive number';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _donationGoalController,
                decoration: const InputDecoration(
                  labelText: 'Donation Goal (optional)',
                ),
                keyboardType: TextInputType.number,
              ),
               const SizedBox(height: 16),

              TextFormField(
                controller: _bitPhoneNumberController,
                decoration: const InputDecoration(
                  labelText: 'Bit Phone Number (for donations)',
                  hintText: 'e.g. 0541234567',
                ),
                keyboardType: TextInputType.phone,
                validator: (val) {
                  if (val == null || val.isEmpty) return 'Required';
                  final pattern = RegExp(
                    r'^0\d{9}$',
                  ); // Basic Israeli phone number validation
                  if (!pattern.hasMatch(val)) return 'Invalid phone number';
                  return null;
                },
              ),
             

              const SizedBox(height: 16),
              Row(
                children: [
                  ElevatedButton.icon(
                    onPressed: _pickDateTime,
                    icon: const Icon(Icons.calendar_today),
                    label: const Text('Pick Date & Time'),
                  ),
                  const SizedBox(width: 10),
                  if (_selectedDateTime != null)
                    Text('${_selectedDateTime!.toLocal()}'.split('.')[0]),
                ],
              ),
              const SizedBox(height: 24),
              _isLoading
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                    onPressed: _submit,
                    child: const Text('Create Event'),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
