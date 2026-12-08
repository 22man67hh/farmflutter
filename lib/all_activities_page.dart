import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_project/interceptor/api_client.dart';
import 'package:intl/intl.dart';

class AllActivitiesPage extends StatefulWidget {
  const AllActivitiesPage({super.key});

  @override
  State<AllActivitiesPage> createState() => _AllActivitiesPageState();
}

class _AllActivitiesPageState extends State<AllActivitiesPage> {
  final ApiClient _apiClient = ApiClient();
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _allActivities = [];
  String _selectedFilter = 'All'; // 'All', 'Income', 'Expense'
  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _fetchAllActivities();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchAllActivities() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final activities = <Map<String, dynamic>>[];
      var page = 1;
      bool hasNextPage;
      do {
        final response = await _apiClient.dio.get(
          '/crops',
          queryParameters: {'page': page, 'limit': 100},
        );
        if (!mounted) return;

        final data = response.data;
        if (data is! Map<String, dynamic> ||
            data['crops'] is! List ||
            data['hasNextPage'] is! bool) {
          throw const FormatException('Invalid crops response');
        }

        for (final crop in data['crops'] as List) {
          if (crop is! Map<String, dynamic> || crop['expenses'] is! List) {
            throw const FormatException('Invalid crop expenses');
          }
          for (final expense in crop['expenses'] as List) {
            if (expense is! Map<String, dynamic>) {
              throw const FormatException('Invalid crop expense');
            }
            activities.add({
              ...expense,
              'crop': {'name': crop['name']},
              'type': 'expense',
            });
          }
        }
        hasNextPage = data['hasNextPage'] as bool;
        page++;
      } while (hasNextPage);

      activities.sort((a, b) {
        final first = DateTime.tryParse(a['createdAt'].toString());
        final second = DateTime.tryParse(b['createdAt'].toString());
        if (first == null) return second == null ? 0 : 1;
        if (second == null) return -1;
        return second.compareTo(first);
      });
      _allActivities = activities;
    } on DioException catch (e) {
      if (!mounted) return;
      final status = e.response?.statusCode;
      _loadError = switch (status) {
        401 => 'Your session expired. Sign in again to load activities.',
        null => 'Could not reach the server. Check your connection.',
        _ => 'Could not load activities (HTTP $status).',
      };
      debugPrint('Error fetching activities: ${e.type}, HTTP $status');
    } on FormatException catch (e) {
      if (!mounted) return;
      _loadError = 'The server returned an unexpected activities response.';
      debugPrint('Error fetching activities: ${e.message}');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  List<Map<String, dynamic>> get _filteredActivities {
    final query = _searchController.text.trim().toLowerCase();

    return _allActivities.where((item) {
      final title = (item['title'] ?? '').toString().toLowerCase();
      final type = (item['type'] ?? 'expense').toString().toLowerCase();

      final matchesSearch = title.contains(query);
      final matchesType =
          _selectedFilter == 'All' ||
          (_selectedFilter == 'Income' && type == 'income') ||
          (_selectedFilter == 'Expense' && type != 'income');

      return matchesSearch && matchesType;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final activities = _filteredActivities;
    final loadError = _loadError;
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        title: const Text(
          "All Activities",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
      ),
      body: Column(
        children: [
          // 1. Search Bar & Filter Chips Header
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: "Search fertilizer, seeds, harvest...",
                    prefixIcon: const Icon(Icons.search, color: Colors.green),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              setState(_searchController.clear);
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.grey[100],
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: ['All', 'Income', 'Expense'].map((filter) {
                    final isSelected = _selectedFilter == filter;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: ChoiceChip(
                        label: Text(filter),
                        selected: isSelected,
                        selectedColor: Colors.green,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) {
                          setState(() {
                            _selectedFilter = filter;
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          // 2. Activity List with Pull-to-Refresh
          Expanded(
            child: RefreshIndicator(
              color: Colors.green,
              onRefresh: _fetchAllActivities,
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: Colors.green),
                    )
                  : loadError != null
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      children: [
                        const SizedBox(height: 100),
                        Text(loadError, textAlign: TextAlign.center),
                        Center(
                          child: TextButton(
                            onPressed: _fetchAllActivities,
                            child: const Text('Retry'),
                          ),
                        ),
                      ],
                    )
                  : activities.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 120),
                        Center(
                          child: Text(
                            "No matching activities found",
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                        ),
                      ],
                    )
                  : ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      itemCount: activities.length,
                      itemBuilder: (context, index) {
                        final activity = activities[index];
                        final amount =
                            double.tryParse(activity['amount'].toString()) ?? 0;
                        final isIncome =
                            (activity['type'] ?? '').toString().toLowerCase() ==
                            'income';

                        // Nested crop name & quantity info
                        final String? cropName = activity['crop']?['name'];
                        final quantity = activity['quantity'];
                        final String unit = activity['unit'] ?? '';
                        final bool isPaid = activity['isPaid'] ?? true;

                        // Date parsing (checks expenseDate first, then createdAt)
                        String dateLabel = '';
                        final rawDate =
                            activity['expenseDate'] ?? activity['createdAt'];
                        if (rawDate != null) {
                          final parsed = DateTime.tryParse(rawDate.toString());
                          if (parsed != null) {
                            dateLabel = DateFormat(
                              'MMM d, yyyy',
                            ).format(parsed);
                          }
                        }

                        // Build subtitle parts: "Rice • 25 KG • Dec 5, 2026"
                        final subtitleParts = <String>[
                          if (cropName != null && cropName.isNotEmpty) cropName,
                          if (quantity != null) '$quantity $unit'.trim(),
                          if (dateLabel.isNotEmpty) dateLabel,
                        ];

                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.06),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                height: 44,
                                width: 44,
                                decoration: BoxDecoration(
                                  color: isIncome
                                      ? Colors.green.withValues(alpha: 0.12)
                                      : Colors.redAccent.withValues(
                                          alpha: 0.12,
                                        ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  isIncome
                                      ? Icons.arrow_downward_rounded
                                      : Icons.arrow_upward_rounded,
                                  color: isIncome
                                      ? Colors.green
                                      : Colors.redAccent,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      activity['title'] ?? 'Untitled',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    if (subtitleParts.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        subtitleParts.join(' • '),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    "${isIncome ? '+' : '-'} Rs. ${NumberFormat('#,##0.00').format(amount)}",
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: isIncome
                                          ? Colors.green
                                          : Colors.redAccent,
                                    ),
                                  ),
                                  if (!isPaid) ...[
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.orange.withValues(
                                          alpha: 0.15,
                                        ),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        "Unpaid",
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.deepOrange,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
