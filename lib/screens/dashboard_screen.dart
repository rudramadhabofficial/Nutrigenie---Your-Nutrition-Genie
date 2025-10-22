import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:nutrigenie/services/gemini_service.dart';
import 'package:nutrigenie/services/storage_service.dart';
import 'package:nutrigenie/screens/report_screen.dart';

class DayMealInput {
  File? image;
  String description;
  DayMealInput({this.image, this.description = ''});
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _mealTextController = TextEditingController();
  String _selectedMealType = '';
  String _analysisResult = '';
  bool _isLoading = false;
  File? _selectedImage;

  // NEW: For Day Mode
  final Map<String, DayMealInput> _dayMeals = {
    'Breakfast': DayMealInput(),
    'Lunch': DayMealInput(),
    'Snacks': DayMealInput(),
    'Dinner': DayMealInput(),
  };
  String _dayAnalysisResult = '';

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  Future<void> _pickSingleImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }

  Future<void> _pickDayImage(String mealType) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _dayMeals[mealType]!.image = File(pickedFile.path);
      });
    }
  }

  Future<void> _analyzeSingleMeal() async {
    if (_selectedMealType.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a meal type')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final result = await GeminiService.analyzeMeals(
        mealType: _selectedMealType,
        description: _mealTextController.text,
        imagePath: _selectedImage?.path,
      );

      setState(() => _analysisResult = result);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _analyzeDayMeals() async {
    setState(() {
      _isLoading = true;
      _dayAnalysisResult = '';
    });

    String combinedReport = '';
    for (final entry in _dayMeals.entries) {
      final mealType = entry.key;
      final meal = entry.value;

      if (meal.description.isEmpty && meal.image == null) continue;

      try {
        final result = await GeminiService.analyzeMeals(
          mealType: mealType,
          description: meal.description,
          imagePath: meal.image?.path,
        );
        combinedReport += '\n\n$mealType:\n$result';
      } catch (e) {
        combinedReport += '\n\n$mealType: Error analyzing meal.';
      }
    }

    combinedReport +=
        '\n\nBased on the entire day’s meals, suggest a healthier alternative diet plan with balanced nutrition.';

    try {
      final finalReport = await GeminiService.generateDaySummary(combinedReport);
      setState(() => _dayAnalysisResult = finalReport);
    } catch (e) {
      setState(() => _dayAnalysisResult = combinedReport);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveReport(String data) async {
    final now = DateTime.now();
    final date = '${now.day}-${now.month}-${now.year}';
    await StorageService().saveDailyReport(date, data);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Report saved successfully!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('NutriGenie'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.orange,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: "Single"),
            Tab(text: "Day"),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.assignment),
            tooltip: "View Reports",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ReportScreen()),
              );
            },
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildSingleMealUI(),
          _buildDayMealsUI(),
        ],
      ),
    );
  }

  Widget _buildSingleMealUI() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: ListView(
        children: [
          GestureDetector(
            onTap: _pickSingleImage,
            child: Container(
              height: 150,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.3),
                border: Border.all(color: Colors.orange),
                borderRadius: BorderRadius.circular(15),
              ),
              child: _selectedImage == null
                  ? const Center(
                      child: Text(
                        'Tap to select image',
                        style: TextStyle(color: Colors.orange, fontSize: 16),
                      ),
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: Image.file(
                        _selectedImage!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _mealTextController,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Describe your meal',
              labelStyle: TextStyle(color: Colors.orange),
              hintText: 'e.g. Rice, Dal, Banana',
              hintStyle: TextStyle(color: Colors.white70),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 10,
            children: ['Breakfast', 'Lunch', 'Snacks', 'Dinner']
                .map((meal) => ChoiceChip(
                      label: Text(meal),
                      selected: _selectedMealType == meal,
                      onSelected: (selected) {
                        setState(() {
                          _selectedMealType = selected ? meal : '';
                        });
                      },
                      selectedColor: Colors.orange,
                      backgroundColor: Colors.black.withOpacity(0.2),
                      labelStyle: TextStyle(
                        color: _selectedMealType == meal
                            ? Colors.black
                            : Colors.orange,
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _isLoading ? null : _analyzeSingleMeal,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
            child: _isLoading
                ? const CircularProgressIndicator()
                : const Text('Analyze'),
          ),
          if (_analysisResult.isNotEmpty) ...[
            const SizedBox(height: 20),
            _buildResultCard(_analysisResult),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => _saveReport(_analysisResult),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              child: const Text('Save to Report'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDayMealsUI() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: ListView(
        children: [
          ..._dayMeals.keys.map((mealType) {
            final meal = _dayMeals[mealType]!;
            return Card(
              color: Colors.black.withOpacity(0.4), // ✅ Transparent black card
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
                side: const BorderSide(color: Colors.orange, width: 1),
              ),
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mealType,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () => _pickDayImage(mealType),
                      child: Container(
                        height: 100,
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.3),
                          border: Border.all(color: Colors.orange),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: meal.image == null
                            ? const Center(
                                child: Text(
                                  'Tap to select image',
                                  style: TextStyle(color: Colors.white70),
                                ),
                              )
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.file(
                                  meal.image!,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      onChanged: (value) =>
                          _dayMeals[mealType]!.description = value,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Describe this meal',
                        labelStyle: TextStyle(color: Colors.orange),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _isLoading ? null : _analyzeDayMeals,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
            child: _isLoading
                ? const CircularProgressIndicator()
                : const Text('Analyze Day'),
          ),
          if (_dayAnalysisResult.isNotEmpty) ...[
            const SizedBox(height: 20),
            _buildResultCard(_dayAnalysisResult),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => _saveReport(_dayAnalysisResult),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              child: const Text('Save to Report'),
            ),
          ]
        ],
      ),
    );
  }

  Widget _buildResultCard(String result) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.5),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.orange, width: 1),
      ),
      child: Text(
        result,
        style: const TextStyle(color: Colors.white, fontSize: 16),
      ),
    );
  }
}
