import 'package:flutter/material.dart';
import '../../models/member.dart';
import '../../services/member_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/connection_banner.dart';
import 'member_form_screen.dart';

class MembersScreen extends StatefulWidget {
  const MembersScreen({super.key});

  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  List<Member> _members = [];
  bool _loading = true;
  bool _offline = false;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final result = await MemberService.instance.list(search: _searchCtrl.text.trim());
    if (!mounted) return;
    if (result.success) {
      final members = (result.data!['data']['members'] as List).map((e) => Member.fromJson(e)).toList();
      setState(() {
        _members = members;
        _offline = false;
        _loading = false;
      });
    } else {
      setState(() {
        _offline = result.isNetworkError;
        _loading = false;
      });
    }
  }

  Future<void> _delete(Member m) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete member?'),
        content: Text('Remove ${m.name} (${m.rollNumber}) from the club list? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Delete', style: TextStyle(color: AppColors.danger))),
        ],
      ),
    );
    if (confirm != true) return;

    final result = await MemberService.instance.remove(m.id);
    if (!mounted) return;
    if (result.success) {
      _load();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('All Members')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryGreen,
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Add'),
        onPressed: () async {
          final saved = await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MemberFormScreen()));
          if (saved == true) _load();
        },
      ),
      body: Column(
        children: [
          if (_offline) ConnectionBanner(onRetry: _load),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: TextField(
              controller: _searchCtrl,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                hintText: 'Search by roll number or name',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: IconButton(icon: const Icon(Icons.arrow_forward_rounded), onPressed: _load),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _members.isEmpty
                    ? const Center(child: Text('No members found.', style: TextStyle(color: AppColors.textMuted)))
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 90),
                          itemCount: _members.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, i) {
                            final m = _members[i];
                            return Container(
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                              child: ListTile(
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                leading: const CircleAvatar(backgroundColor: Color(0x1F17B84E), child: Icon(Icons.person_rounded, color: AppColors.primaryGreen)),
                                title: Text(m.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                subtitle: Text('${m.rollNumber}${m.dept.isNotEmpty ? ' • ${m.dept}' : ''}'),
                                trailing: PopupMenuButton<String>(
                                  onSelected: (value) async {
                                    if (value == 'edit') {
                                      final saved = await Navigator.of(context).push(MaterialPageRoute(builder: (_) => MemberFormScreen(member: m)));
                                      if (saved == true) _load();
                                    } else if (value == 'delete') {
                                      _delete(m);
                                    }
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                                  ],
                                ),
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
