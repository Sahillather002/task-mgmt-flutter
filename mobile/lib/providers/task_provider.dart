import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/task.dart';
import '../services/api_service.dart';

class TaskProvider extends ChangeNotifier {
  List<Task> _tasks = [];
  bool _isLoading = false;
  String? _error;
  int _page = 1;
  int _totalPages = 1;
  int _total = 0;
  String? _statusFilter;
  String? _searchQuery;

  List<Task> get tasks => _tasks;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get page => _page;
  int get totalPages => _totalPages;
  int get total => _total;

  Future<void> fetchTasks({bool refresh = false}) async {
    if (refresh) {
      _page = 1;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final queryParams = <String, String>{
        'page': _page.toString(),
        'limit': '10',
      };
      if (_statusFilter != null) queryParams['status'] = _statusFilter!;
      if (_searchQuery != null && _searchQuery!.isNotEmpty) {
        queryParams['search'] = _searchQuery!;
      }

      final response = await ApiService.request('GET', '/tasks', queryParams: queryParams);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final tasksList = (data['tasks'] as List).map((t) => Task.fromJson(t)).toList();
        
        if (refresh || _page == 1) {
          _tasks = tasksList;
        } else {
          _tasks.addAll(tasksList);
        }
        
        _totalPages = data['pagination']['totalPages'];
        _total = data['pagination']['total'];
      } else {
        final data = jsonDecode(response.body);
        _error = data['error'] ?? 'Failed to fetch tasks';
      }
    } catch (e) {
      _error = 'Network error. Please try again.';
    }

    _isLoading = false;
    notifyListeners();
  }

  void setStatusFilter(String? status) {
    _statusFilter = status;
    fetchTasks(refresh: true);
  }

  void setSearchQuery(String? query) {
    _searchQuery = query;
    fetchTasks(refresh: true);
  }

  Future<bool> createTask(Map<String, dynamic> taskData) async {
    try {
      final response = await ApiService.request('POST', '/tasks', body: taskData);

      if (response.statusCode == 201) {
        await fetchTasks(refresh: true);
        return true;
      } else {
        final data = jsonDecode(response.body);
        _error = data['error'] ?? 'Failed to create task';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Network error. Please try again.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateTask(String id, Map<String, dynamic> taskData) async {
    try {
      final response = await ApiService.request('PATCH', '/tasks/$id', body: taskData);

      if (response.statusCode == 200) {
        await fetchTasks(refresh: true);
        return true;
      } else {
        final data = jsonDecode(response.body);
        _error = data['error'] ?? 'Failed to update task';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Network error. Please try again.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteTask(String id) async {
    try {
      final response = await ApiService.request('DELETE', '/tasks/$id');

      if (response.statusCode == 200) {
        _tasks.removeWhere((t) => t.id == id);
        _total--;
        notifyListeners();
        return true;
      } else {
        final data = jsonDecode(response.body);
        _error = data['error'] ?? 'Failed to delete task';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Network error. Please try again.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> toggleTask(String id) async {
    try {
      final response = await ApiService.request('PATCH', '/tasks/$id/toggle');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final updatedTask = Task.fromJson(data);
        final index = _tasks.indexWhere((t) => t.id == id);
        if (index != -1) {
          _tasks[index] = updatedTask;
          notifyListeners();
        }
        return true;
      } else {
        final data = jsonDecode(response.body);
        _error = data['error'] ?? 'Failed to toggle task';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Network error. Please try again.';
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
