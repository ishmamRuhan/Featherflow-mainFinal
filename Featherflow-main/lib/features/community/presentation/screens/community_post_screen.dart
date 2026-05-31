import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:featherflow/core/services/api_service.dart';
import 'package:featherflow/core/theme/theme.dart';

class CommunityPostScreen extends StatefulWidget {
  const CommunityPostScreen({super.key, required this.postId});

  final String postId;

  @override
  State<CommunityPostScreen> createState() => _CommunityPostScreenState();
}

class _CommunityPostScreenState extends State<CommunityPostScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _post;
  List<Map<String, dynamic>> _comments = [];
  final _commentController = TextEditingController();
  bool _isSubmittingComment = false;
  bool _likeBusy = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait([
        ApiService.get('/community/posts/${widget.postId}/'),
        ApiService.get('/community/comments/', params: {'post': widget.postId}),
      ]);

      final postData = ((results[0].data as Map?)?['data'] as Map?) ?? {};
      // Unwrap {success, data: {results: [...]}} envelope for comments
      final commentsEnvelope = (results[1].data as Map?)?['data'];
      List<dynamic> rawComments;
      if (commentsEnvelope is Map) {
        rawComments = (commentsEnvelope['results'] as List?) ?? [];
      } else if (commentsEnvelope is List) {
        rawComments = commentsEnvelope;
      } else {
        rawComments = [];
      }

      if (mounted) {
        setState(() {
          _post = Map<String, dynamic>.from(postData);
          _comments = rawComments.map((e) => Map<String, dynamic>.from(e as Map)).toList();
          _isLoading = false;
        });
      }
    } on DioException {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submitComment() async {
    final body = _commentController.text.trim();
    if (body.isEmpty) return;

    setState(() => _isSubmittingComment = true);
    try {
      await ApiService.post('/community/comments/', data: {
        'post': int.tryParse(widget.postId) ?? widget.postId,
        'body': body,
      });
      _commentController.clear();
      await _loadData();
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiService.errorMessage(e)), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmittingComment = false);
    }
  }

  Future<void> _toggleLike() async {
    if (_post == null || _likeBusy) return;
    final wasLiked = _post!['is_liked'] == true;
    setState(() {
      _likeBusy = true;
      _post = {
        ..._post!,
        'is_liked': !wasLiked,
        'like_count': ((_post!['like_count'] ?? 0) as int) + (wasLiked ? -1 : 1),
      };
    });
    try {
      await ApiService.post('/community/posts/${widget.postId}/like/');
    } on DioException {
      if (mounted) {
        setState(() => _post = {
          ..._post!,
          'is_liked': wasLiked,
          'like_count': ((_post!['like_count'] ?? 0) as int) + (wasLiked ? 1 : -1),
        });
      }
    } finally {
      if (mounted) setState(() => _likeBusy = false);
    }
  }

  static String _authorName(dynamic email) {
    if (email == null || email == 'Anonymous') return 'Anonymous';
    final s = email.toString();
    return s.contains('@') ? s.split('@')[0] : s;
  }

  static String _timeAgo(dynamic createdAt) {
    if (createdAt == null) return '';
    try {
      final dt = DateTime.parse(createdAt.toString()).toLocal();
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 1) return 'just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
      if (diff.inHours < 24) return '${diff.inHours} hour${diff.inHours > 1 ? 's' : ''} ago';
      return '${diff.inDays} day${diff.inDays > 1 ? 's' : ''} ago';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Post',
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _post == null
              ? const Center(child: Text('Post not found.', style: TextStyle(color: AppColors.hint)))
              : Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        children: [
                          _PostCard(post: _post!, onLike: _toggleLike),
                          const SizedBox(height: AppSpacing.lg),
                          Row(
                            children: [
                              Text(
                                'Comments',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.secondary.withValues(alpha: 0.12),
                                  borderRadius: AppRadius.fullAll,
                                ),
                                child: Text(
                                  '${_comments.length}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.secondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          if (_comments.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                              child: Text(
                                'No comments yet. Be the first to reply!',
                                style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                              ),
                            )
                          else
                            ..._comments.map((c) => _CommentRow(comment: c, timeAgo: _timeAgo, authorName: _authorName)),
                        ],
                      ),
                    ),
                    _CommentInput(
                      controller: _commentController,
                      isSubmitting: _isSubmittingComment,
                      onSubmit: _submitComment,
                    ),
                  ],
                ),
    );
  }
}

class _PostCard extends StatelessWidget {
  final Map<String, dynamic> post;
  final VoidCallback? onLike;

  const _PostCard({required this.post, this.onLike});

  static String _authorName(dynamic email) {
    if (email == null || email == 'Anonymous') return 'Anonymous';
    final s = email.toString();
    return s.contains('@') ? s.split('@')[0] : s;
  }

  static String _timeAgo(dynamic createdAt) {
    if (createdAt == null) return '';
    try {
      final dt = DateTime.parse(createdAt.toString()).toLocal();
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 1) return 'just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
      if (diff.inHours < 24) return '${diff.inHours} hour${diff.inHours > 1 ? 's' : ''} ago';
      return '${diff.inDays} day${diff.inDays > 1 ? 's' : ''} ago';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool official = post['is_official'] == true;
    final bool anon = post['is_anonymous'] == true;
    final String authorName = anon ? 'Anonymous' : _authorName(post['author_email']);
    final String initial = authorName.isNotEmpty ? authorName[0].toUpperCase() : 'A';
    final List<dynamic> tags = (post['tags'] as List?) ?? [];
    final int likeCount = (post['like_count'] ?? 0) as int;
    final int commentCount = (post['comment_count'] ?? 0) as int;
    final int viewCount = (post['view_count'] ?? 0) as int;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: official ? AppColors.secondary.withValues(alpha: 0.04) : Colors.white,
        borderRadius: AppRadius.lgAll,
        border: Border.all(
          color: official ? AppColors.secondary.withValues(alpha: 0.2) : Colors.grey.shade200,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: official
                    ? AppColors.secondary
                    : AppColors.secondary.withValues(alpha: 0.15),
                child: Text(
                  initial,
                  style: TextStyle(
                    color: official ? Colors.white : AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          authorName,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (official) ...[
                          const SizedBox(width: AppSpacing.xs),
                          const Icon(Icons.check_circle, size: 15, color: Colors.green),
                        ],
                      ],
                    ),
                    Text(
                      _timeAgo(post['created_at']),
                      style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (post['is_pinned'] == true)
                const Icon(Icons.push_pin, size: 16, color: AppColors.secondary),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            (post['body'] as String?) ?? '',
            style: TextStyle(color: Colors.grey.shade800, fontSize: 14, height: 1.6),
          ),
          if (tags.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              children: tags.map((tag) => Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.08),
                  borderRadius: AppRadius.fullAll,
                  border: Border.all(color: AppColors.secondary.withValues(alpha: 0.2)),
                ),
                child: Text(
                  '#$tag',
                  style: const TextStyle(color: AppColors.secondary, fontSize: 11, fontWeight: FontWeight.w500),
                ),
              )).toList(),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              GestureDetector(
                onTap: onLike,
                child: Row(
                  children: [
                    Icon(
                      post['is_liked'] == true ? Icons.thumb_up : Icons.thumb_up_outlined,
                      size: 18,
                      color: post['is_liked'] == true ? AppColors.secondary : Colors.grey.shade500,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$likeCount',
                      style: TextStyle(
                        fontSize: 12,
                        color: post['is_liked'] == true ? AppColors.secondary : Colors.grey.shade500,
                        fontWeight: post['is_liked'] == true ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Icon(Icons.comment_outlined, size: 14, color: Colors.grey.shade500),
              const SizedBox(width: 4),
              Text('$commentCount', style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
              const SizedBox(width: AppSpacing.md),
              Icon(Icons.visibility_outlined, size: 14, color: Colors.grey.shade500),
              const SizedBox(width: 4),
              Text('$viewCount', style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
            ],
          ),
        ],
      ),
    );
  }
}

class _CommentRow extends StatelessWidget {
  final Map<String, dynamic> comment;
  final String Function(dynamic) timeAgo;
  final String Function(dynamic) authorName;

  const _CommentRow({
    required this.comment,
    required this.timeAgo,
    required this.authorName,
  });

  @override
  Widget build(BuildContext context) {
    final String name = authorName(comment['author_email']);
    final String initial = name.isNotEmpty ? name[0].toUpperCase() : 'A';

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: AppColors.secondary.withValues(alpha: 0.15),
            child: Text(
              initial,
              style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 12),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F7F7),
                borderRadius: AppRadius.mdAll,
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        timeAgo(comment['created_at']),
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    (comment['body'] as String?) ?? '',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade800, height: 1.4),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentInput extends StatelessWidget {
  final TextEditingController controller;
  final bool isSubmitting;
  final VoidCallback onSubmit;

  const _CommentInput({
    required this.controller,
    required this.isSubmitting,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.sm,
        bottom: AppSpacing.sm + MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              style: const TextStyle(color: Colors.black87, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Write a comment...',
                hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                border: OutlineInputBorder(
                  borderRadius: AppRadius.lgAll,
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: AppRadius.lgAll,
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: const OutlineInputBorder(
                  borderRadius: AppRadius.lgAll,
                  borderSide: BorderSide(color: AppColors.secondary),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                isDense: true,
              ),
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSubmit(),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          SizedBox(
            width: 40,
            height: 40,
            child: ElevatedButton(
              onPressed: isSubmitting ? null : onSubmit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                padding: EdgeInsets.zero,
                shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
              ),
              child: isSubmitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.send, color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
    );
  }
}
