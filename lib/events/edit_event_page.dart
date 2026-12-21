import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import '../services/cloudinary_service.dart';
import 'event_model.dart';
import '../ai_suggestions/events_csv.dart';

class EditEventPage extends StatefulWidget {
  final Event event;
  const EditEventPage({super.key, required this.event});

  @override
  State<EditEventPage> createState() => _EditEventPageState();
}

class _EditEventPageState extends State<EditEventPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _bitPhoneNumberController;

  late TextEditingController _titleController;
  late TextEditingController _descController;
  late TextEditingController _shortDescController;
  late TextEditingController _maxParticipantsController;
  late TextEditingController _donationGoalController;

  late String _selectedCategory;
  late String _selectedCharity;
  late String _selectedCity;
  late DateTime _selectedDateTime;

  File? _newImageFile;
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

  final List<String> _citiesInIsrael = [
    'Jerusalem',
    'Tel Aviv',
    'Haifa',
    'Beersheba',
    'Eilat',
    'Nazareth',
    'Netanya',
    'Rishon LeZion',
    'Petah Tikva',
    'Ashdod',
    'Holon',
    'Herzliya',
    'Acre',
    'Tiberias',
    'Ra’anana',
    'Kfar Saba',
    'Modiin',
    'Rehovot',
    'Hadera',
    'Bat Yam',
  ];
  

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.event.title);
    _descController = TextEditingController(text: widget.event.description);
    _shortDescController = TextEditingController(
      text: widget.event.shortDescription,
    );
    _bitPhoneNumberController = TextEditingController(
      text: widget.event.toMap()['bitPhoneNumber'] ?? '',
    );

    _maxParticipantsController = TextEditingController(
      text: widget.event.maxParticipants.toString(),
    );
    _donationGoalController = TextEditingController(
      text: widget.event.donationGoal.toString(),
    );

    _selectedCategory = widget.event.category;
    _selectedCharity = widget.event.charityId;
    _selectedCity = widget.event.location;
    _selectedDateTime = widget.event.dateTime;

    if (!_charities.contains(_selectedCharity)) {
      _charities.add(_selectedCharity);
    }
    if (!_citiesInIsrael.contains(_selectedCity)) {
      _citiesInIsrael.add(_selectedCity);
    }
  }

  Future<void> _pickNewImage() async {
    final pickedFile = await ImagePicker().pickImage(
      source: ImageSource.gallery,
    );
    if (pickedFile != null) {
      setState(() {
        _newImageFile = File(pickedFile.path);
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
      initialDate: _selectedDateTime,
      firstDate: DateTime(2000), // or any date far in the past
      lastDate: DateTime(2100),
    );

    if (pickedDate == null) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDateTime),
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
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      String imageUrl = widget.event.imageUrl;

      if (_newImageFile != null) {
        final uploaded = await _uploadImage(_newImageFile!);
        if (uploaded != null) imageUrl = uploaded;
      }

      final maxParticipants =
          int.tryParse(_maxParticipantsController.text) ?? 0;
      final donationGoal = double.tryParse(_donationGoalController.text) ?? 0.0;

      await FirebaseFirestore.instance
          .collection('events')
          .doc(widget.event.id)
          .update({
            'title': _titleController.text,
            'description': _descController.text,
            'shortDescription': _shortDescController.text,
            'category': _selectedCategory,
            'charityId': _selectedCharity,
            'location': _selectedCity,
            'dateTime': Timestamp.fromDate(_selectedDateTime),
            'imageUrl': imageUrl,
            'maxParticipants': maxParticipants,
            'donationGoal': donationGoal,
            'bitPhoneNumber': _bitPhoneNumberController.text,
          });

      // ✅ Export updated list to CSV

      final snapshot =
          await FirebaseFirestore.instance.collection('events').get();

      final updatedEvents =
          snapshot.docs.map((doc) => Event.fromFirestore(doc)).toList();

      await EventCSVExporter.exportFromList(updatedEvents);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Event updated successfully!')),
      );

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteEvent() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (_) => AlertDialog(
            title: const Text('Delete Event'),
            content: const Text('Are you sure you want to delete this event?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Delete'),
              ),
            ],
          ),
    );

    if (confirm == true) {
      try {
        await FirebaseFirestore.instance
            .collection('events')
            .doc(widget.event.id)
            .delete();

        final snapshot =
            await FirebaseFirestore.instance.collection('events').get();

        final updatedEvents =
            snapshot.docs.map((doc) => Event.fromFirestore(doc)).toList();

        await EventCSVExporter.exportFromList(updatedEvents);

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Event deleted')));
        if (mounted) Navigator.pop(context);
      } catch (e) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error deleting event: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentImage = widget.event.imageUrl;

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Event')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              GestureDetector(
                onTap: _pickNewImage,
                child: CircleAvatar(
                  radius: 50,
                  backgroundImage:
                      _newImageFile != null
                          ? FileImage(_newImageFile!)
                          : currentImage.isNotEmpty
                          ? NetworkImage(currentImage) as ImageProvider
                          : null,
                  child:
                      _newImageFile == null && currentImage.isEmpty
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
              DropdownButtonFormField<String>(
                value:
                    _citiesInIsrael.contains(_selectedCity)
                        ? _selectedCity
                        : null,
                hint: const Text('Select City'),
                decoration: const InputDecoration(labelText: 'Location'),
                items:
                    _citiesInIsrael
                        .toSet()
                        .map(
                          (city) =>
                              DropdownMenuItem(value: city, child: Text(city)),
                        )
                        .toList(),
                onChanged: (val) => setState(() => _selectedCity = val!),
                validator: (val) => val == null ? 'Please select a city' : null,
              ),

              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value:
                    _categories.contains(_selectedCategory)
                        ? _selectedCategory
                        : null,
                hint: const Text('Select Category'),
                items:
                    _categories
                        .toSet()
                        .map(
                          (cat) =>
                              DropdownMenuItem(value: cat, child: Text(cat)),
                        )
                        .toList(),
                onChanged: (val) => setState(() => _selectedCategory = val!),
                validator:
                    (val) => val == null ? 'Please select a category' : null,
              ),

              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value:
                    _charities.contains(_selectedCharity)
                        ? _selectedCharity
                        : null,
                hint: const Text('Select Charity'),
                items:
                    _charities
                        .toSet()
                        .map(
                          (charity) => DropdownMenuItem(
                            value: charity,
                            child: Text(charity),
                          ),
                        )
                        .toList(),
                onChanged: (val) => setState(() => _selectedCharity = val!),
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
                  final pattern = RegExp(r'^0\d{9}$');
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
                  Text('${_selectedDateTime.toLocal()}'.split('.')[0]),
                ],
              ),
              const SizedBox(height: 24),
              _isLoading
                  ? const CircularProgressIndicator()
                  : Column(
                    children: [
                      ElevatedButton.icon(
                        onPressed: _submit,
                        icon: const Icon(Icons.save),
                        label: const Text('Update Event'),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: _deleteEvent,
                        icon: const Icon(Icons.delete),
                        label: const Text('Delete Event'),
                        style: ElevatedButton.styleFrom(
                          
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,  
                      
                        ),
                      ),
                    ],
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

