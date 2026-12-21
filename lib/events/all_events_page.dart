import 'package:dropdown_search/dropdown_search.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'event_model.dart';
import 'event_details_page.dart';

class AllEventsPage extends StatefulWidget {
  const AllEventsPage({super.key});

  @override
  State<AllEventsPage> createState() => _AllEventsPageState();
}

class _AllEventsPageState extends State<AllEventsPage> {
  String? _selectedCategory;
  String? _selectedCharity;
  String? _selectedCity;
  bool _onlyLive = false;
  bool _onlyAvailable = false;
  String _sortOption = 'Date (Upcoming First)';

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

 final List<String> _cities = [
    'Jerusalem', 'Tel Aviv', 'Haifa', 'Rishon LeZion', 'Petah Tikva', 'Ashdod', 'Netanya', 'Beersheba', 'Bnei Brak',
    'Holon', 'Ramat Gan', 'Ashkelon', 'Rehovot', 'Bat Yam', 'Herzliya', 'Kfar Saba', 'Hadera', 'Modi\'in-Maccabim-Re\'ut',
    'Lod', 'Nazareth', 'Ramla', 'Ra\'anana', 'Givatayim', 'Nahariya', 'Acre', 'Eilat', 'Tiberias', 'Sakhnin',
    'Umm al-Fahm', 'Kiryat Ata', 'Kiryat Gat', 'Kiryat Motzkin', 'Kiryat Yam', 'Kiryat Bialik', 'Kiryat Ono', 'Yavne',
    'Or Yehuda', 'Dimona', 'Tira', 'Sderot', 'Ma\'alot-Tarshiha', 'Migdal HaEmek', 'Arad', 'Tayibe', 'Tamra', 'Netivot',
    'Karmiel', 'Yokneam Illit', 'Zefat', 'Beit Shemesh', 'Beit She\'an', 'Jisr az-Zarqa', 'Daliyat al-Karmel',
    'Kafr Qasim', 'Kafr Kanna', 'Kafr Manda', 'Kafr Yasif', 'Majd al-Krum',
    // ...add more as needed
  ];
  final List<String> _charities = [
    'Animal Rescue', 'Environmental Protection', 'Children\'s Education', 'Health and Wellness', 'Community Development',
    'Disaster Relief', 'Human Rights', 'Elderly Care', 'Food Security', 'Women\'s Empowerment', 'Refugee Support',
    'Arts & Culture', 'Youth Programs', 'Medical Aid', 'Special Needs', 'Education for All', 'Sports for Good',
    'Technology Access', 'Mental Health', 'Clean Water',
    // ...add more as needed
  ];

  final List<String> _sortOptions = [
    'Date (Upcoming First)',
    'Date (Newest First)',
    'Most Popular',
    'Highest Donations',
    'Closest to Full',
    'Lowest Spots Left',
    'Alphabetical (A-Z)',
  ];

  Widget _buildStatusBadge(Event event) {
    final isEnded = event.dateTime.isBefore(DateTime.now());
    if (isEnded) return _buildBadge('ENDED', Colors.grey);
    if (event.isLive) return _buildBadge('LIVE', Colors.red);
    return const SizedBox.shrink();
  }

  Widget _buildBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: const Text('Filter Events'),
          content: SingleChildScrollView(
            child: Column(
              children: [
                DropdownSearch<String>(
                  items: ['All', ..._categories],
                  selectedItem: _selectedCategory ?? 'All',
                  dropdownDecoratorProps: const DropDownDecoratorProps(
                    dropdownSearchDecoration: InputDecoration(
                      labelText: 'Category',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  popupProps: const PopupProps.menu(
                    showSearchBox: true,
                    searchFieldProps: TextFieldProps(
                      decoration: InputDecoration(
                        hintText: 'Search category...',
                      ),
                    ),
                  ),
                  filterFn: (cat, filter) => cat.toLowerCase().contains(filter.toLowerCase()),
                  onChanged: (val) {
                    setStateDialog(() => _selectedCategory = val == 'All' ? null : val);
                    setState(() {});
                  },
                  clearButtonProps: const ClearButtonProps(isVisible: true),
                ),
                const SizedBox(height: 8),
                DropdownSearch<String>(
                  items: ['All', ..._cities],
                  selectedItem: _selectedCity ?? 'All',
                  dropdownDecoratorProps: const DropDownDecoratorProps(
                    dropdownSearchDecoration: InputDecoration(
                      labelText: 'City',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  popupProps: const PopupProps.menu(
                    showSearchBox: true,
                    constraints: BoxConstraints(maxHeight: 350),
                    searchFieldProps: TextFieldProps(
                      decoration: InputDecoration(
                        hintText: 'Search city...',
                      ),
                    ),
                  ),
                  filterFn: (city, filter) => city.toLowerCase().contains(filter.toLowerCase()),
                  onChanged: (val) {
                    setStateDialog(() => _selectedCity = val == 'All' ? null : val);
                    setState(() {});
                  },
                  clearButtonProps: const ClearButtonProps(isVisible: true),
                ),
                const SizedBox(height: 8),
                DropdownSearch<String>(
                  items: ['All', ..._charities],
                  selectedItem: _selectedCharity ?? 'All',
                  dropdownDecoratorProps: const DropDownDecoratorProps(
                    dropdownSearchDecoration: InputDecoration(
                      labelText: 'Charity',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  popupProps: const PopupProps.menu(
                    showSearchBox: true,
                    searchFieldProps: TextFieldProps(
                      decoration: InputDecoration(
                        hintText: 'Search charity...',
                      ),
                    ),
                  ),
                  filterFn: (charity, filter) => charity.toLowerCase().contains(filter.toLowerCase()),
                  onChanged: (val) {
                    setStateDialog(() => _selectedCharity = val == 'All' ? null : val);
                    setState(() {});
                  },
                  clearButtonProps: const ClearButtonProps(isVisible: true),
                ),
                SwitchListTile(
                  title: const Text('Only show live events'),
                  value: _onlyLive,
                  onChanged: (val) => setStateDialog(() => _onlyLive = val),
                ),
                SwitchListTile(
                  title: const Text('Only show available events'),
                  value: _onlyAvailable,
                  onChanged: (val) => setStateDialog(() => _onlyAvailable = val),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                setStateDialog(() {
                  _selectedCategory = null;
                  _selectedCity = null;
                  _selectedCharity = null;
                  _onlyLive = false;
                  _onlyAvailable = false;
                });
              },
              child: const Text('Reset'),
            ),
            TextButton(
              onPressed: () {
                setState(() {}); // Apply the filters in parent widget
                Navigator.pop(context);
              },
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
  }

  void _showSortDialog() {
    showDialog(
      context: context,
      builder:
          (_) => AlertDialog(
            title: const Text('Sort Events'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children:
                    _sortOptions.map((option) {
                      return RadioListTile<String>(
                        title: Text(option),
                        value: option,
                        groupValue: _sortOption,
                        onChanged: (val) {
                          setState(() => _sortOption = val!);
                          Navigator.pop(context);
                        },
                      );
                    }).toList(),
              ),
            ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ElevatedButton.icon(
                  onPressed: _showFilterDialog,
                  icon: const Icon(Icons.filter_list),
                  label: const Text('Filter'),
                ),
                ElevatedButton.icon(
                  onPressed: _showSortDialog,
                  icon: const Icon(Icons.sort),
                  label: Text(_sortOption),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream:
                  FirebaseFirestore.instance.collection('events').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError)
                  return const Center(child: Text('Error loading events'));
                if (snapshot.connectionState == ConnectionState.waiting)
                  return const Center(child: CircularProgressIndicator());

                var events =
                    snapshot.data!.docs.map((doc) {
                      return Event.fromMap(
                        doc.id,
                        doc.data()! as Map<String, dynamic>,
                      );
                    }).toList();

                if (_selectedCategory != null) {
                  events =
                      events
                          .where((e) => e.category == _selectedCategory)
                          .toList();
                }
                if (_selectedCity != null) {
                  events =
                      events.where((e) => e.location == _selectedCity).toList();
                }
                if (_selectedCharity != null) {
                  events =
                      events
                          .where((e) => e.charityId == _selectedCharity)
                          .toList();
                }
                if (_onlyLive) {
                  events = events.where((e) => e.isLive).toList();
                }
                if (_onlyAvailable) {
                  events =
                      events
                          .where(
                            (e) => e.currentParticipants < e.maxParticipants,
                          )
                          .toList();
                }

                switch (_sortOption) {
                  case 'Date (Newest First)':
                    events.sort((a, b) => b.dateTime.compareTo(a.dateTime));
                    break;
                  case 'Most Popular':
                    events.sort(
                      (a, b) => b.currentParticipants.compareTo(
                        a.currentParticipants,
                      ),
                    );
                    break;
                  case 'Highest Donations':
                    events.sort(
                      (a, b) =>
                          b.currentDonations.compareTo(a.currentDonations),
                    );
                    break;
                  case 'Closest to Full':
                    events.sort((a, b) {
                      double aRatio =
                          a.maxParticipants == 0
                              ? 0
                              : a.currentParticipants / a.maxParticipants;
                      double bRatio =
                          b.maxParticipants == 0
                              ? 0
                              : b.currentParticipants / b.maxParticipants;
                      return bRatio.compareTo(aRatio);
                    });
                    break;
                  case 'Lowest Spots Left':
                    events.sort((a, b) {
                      int aLeft = a.maxParticipants - a.currentParticipants;
                      int bLeft = b.maxParticipants - b.currentParticipants;
                      return aLeft.compareTo(bLeft);
                    });
                    break;
                  case 'Alphabetical (A-Z)':
                    events.sort((a, b) => a.title.compareTo(b.title));
                    break;
                  default:
                    events.sort((a, b) => a.dateTime.compareTo(b.dateTime));
                }
                if (events.isEmpty)
                  return const Center(
                    child: Text('No events match the filters.'),
                  );

                return ListView.builder(
                  itemCount: events.length,
                  itemBuilder: (context, index) {
                    final event = events[index];
                    return GestureDetector(
                      onTap:
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => EventDetailsPage(event: event),
                            ),
                          ),
                      child: Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(12),
                                bottomLeft: Radius.circular(12),
                              ),
                              child:
                                  event.imageUrl.isNotEmpty
                                      ? Image.network(
                                        event.imageUrl,
                                        width: 100,
                                        height: 100,
                                        fit: BoxFit.cover,
                                      )
                                      : Container(
                                        width: 100,
                                        height: 100,
                                        color: Colors.grey[300],
                                        child: const Icon(
                                          Icons.image,
                                          size: 40,
                                        ),
                                      ),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            event.title,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                            ),
                                          ),
                                        ),
                                        _buildStatusBadge(event),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${event.dateTime.toLocal()} • ${event.location}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      event.shortDescription,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Category: ${event.category}',
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                    Text(
                                      'Charity: ${event.charityId}',
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                    Text(
                                      '👥 Participants:  ${event.currentParticipants} / ${event.maxParticipants} spots',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.teal,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
