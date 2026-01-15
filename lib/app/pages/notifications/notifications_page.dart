import 'package:flutter/material.dart';
import '../../components/common/app_drawer.dart';
import '../../styles/colors.dart';
import '../../styles/text_styles.dart';
import '../../styles/dimensions.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  String _selectedFilter = 'Tous';

  final List<String> _filters = ['Tous', 'Non lues', 'Lues'];

  final List<Map<String, dynamic>> _notifications = [
    {
      'id': '1',
      'title': 'Nouvelle demande de devis',
      'message': 'Vous avez reçu une nouvelle demande de devis pour un service de plomberie',
      'type': 'devis',
      'time': 'Il y a 5 min',
      'isRead': false,
      'icon': Icons.request_quote,
      'color': Colors.blue,
    },
    {
      'id': '2',
      'title': 'Mission acceptée',
      'message': 'Votre demande de service a été acceptée par VitalService',
      'type': 'mission',
      'time': 'Il y a 1 heure',
      'isRead': false,
      'icon': Icons.check_circle,
      'color': AppColors.success,
    },
    {
      'id': '3',
      'title': 'Avis demandé',
      'message': 'N\'oubliez pas de noter votre dernière mission avec Électricien Pro',
      'type': 'avis',
      'time': 'Il y a 2 heures',
      'isRead': true,
      'icon': Icons.star,
      'color': Colors.amber,
    },
    {
      'id': '4',
      'title': 'Paiement reçu',
      'message': 'Votre paiement de 15 000 FCFA a été confirmé',
      'type': 'paiement',
      'time': 'Il y a 3 heures',
      'isRead': true,
      'icon': Icons.payment,
      'color': AppColors.success,
    },
    {
      'id': '5',
      'title': 'Nouveau message',
      'message': 'Vous avez reçu un nouveau message de votre agent',
      'type': 'message',
      'time': 'Il y a 5 heures',
      'isRead': false,
      'icon': Icons.message,
      'color': Colors.orange,
    },
    {
      'id': '6',
      'title': 'Promotion spéciale',
      'message': 'Profitez de -20% sur tous les services de jardinage ce weekend',
      'type': 'promotion',
      'time': 'Il y a 1 jour',
      'isRead': true,
      'icon': Icons.local_offer,
      'color': AppColors.veryfyBlue,
    },
    {
      'id': '7',
      'title': 'Rappel de rendez-vous',
      'message': 'Vous avez un rendez-vous demain à 14h avec Plombier Express',
      'type': 'rappel',
      'time': 'Il y a 2 jours',
      'isRead': true,
      'icon': Icons.calendar_today,
      'color': Colors.purple,
    },
    {
      'id': '8',
      'title': 'Mission terminée',
      'message': 'Votre mission avec Jardinage Pro a été marquée comme terminée',
      'type': 'mission',
      'time': 'Il y a 3 jours',
      'isRead': true,
      'icon': Icons.check_circle_outline,
      'color': AppColors.success,
    },
  ];

  List<Map<String, dynamic>> get _filteredNotifications {
    if (_selectedFilter == 'Tous') {
      return _notifications;
    } else if (_selectedFilter == 'Non lues') {
      return _notifications.where((notif) => !notif['isRead']).toList();
    } else {
      return _notifications.where((notif) => notif['isRead']).toList();
    }
  }

  void _markAsRead(String id) {
    setState(() {
      final index = _notifications.indexWhere((notif) => notif['id'] == id);
      if (index != -1) {
        _notifications[index]['isRead'] = true;
      }
    });
  }

  void _markAllAsRead() {
    setState(() {
      for (var notif in _notifications) {
        notif['isRead'] = true;
      }
    });
  }

  void _deleteNotification(String id) {
    setState(() {
      _notifications.removeWhere((notif) => notif['id'] == id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = _notifications.where((notif) => !notif['isRead']).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            // En-tête
            _buildHeader(unreadCount),
            
            // Filtres
            _buildFilters(),
            
            // Liste des notifications
            Expanded(
              child: _buildNotificationsList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(int unreadCount) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.screenPadding),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Text(
            'Notifications',
            style: AppTextStyles.titleLarge.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          if (unreadCount > 0) ...[
            const SizedBox(width: AppDimensions.spacingS),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.spacingS,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: AppColors.veryfyBlue,
                borderRadius: BorderRadius.circular(AppDimensions.radiusL),
              ),
              child: Text(
                '$unreadCount',
                style: AppTextStyles.bodySmall.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
          const Spacer(),
          if (unreadCount > 0)
            TextButton(
              onPressed: _markAllAsRead,
              child: Text(
                'Tout marquer comme lu',
                style: AppTextStyles.link.copyWith(
                  color: AppColors.veryfyBlue,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.screenPadding,
        vertical: AppDimensions.spacingM,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _filters.map((filter) {
            final isSelected = _selectedFilter == filter;
            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedFilter = filter;
                });
              },
              child: Container(
                margin: const EdgeInsets.only(right: AppDimensions.spacingS),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.spacingL,
                  vertical: AppDimensions.spacingS,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.veryfyBlue : Colors.white,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                  border: Border.all(
                    color: isSelected ? AppColors.veryfyBlue : AppColors.border,
                  ),
                ),
                child: Text(
                  filter,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isSelected ? Colors.white : AppColors.textPrimary,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildNotificationsList() {
    final filtered = _filteredNotifications;
    
    if (filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.notifications_none,
              size: 80,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: AppDimensions.spacingM),
            Text(
              'Aucune notification',
              style: AppTextStyles.titleMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppDimensions.spacingS),
            Text(
              'Vous serez notifié lorsque de nouveaux événements se produiront',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppDimensions.screenPadding),
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        final notification = filtered[index];
        return _buildNotificationCard(notification);
      },
    );
  }

  Widget _buildNotificationCard(Map<String, dynamic> notification) {
    final isRead = notification['isRead'] as bool;
    
    return Dismissible(
      key: Key(notification['id'] as String),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppDimensions.spacingL),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (direction) {
        _deleteNotification(notification['id'] as String);
      },
      child: GestureDetector(
        onTap: () {
          if (!isRead) {
            _markAsRead(notification['id'] as String);
          }
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: AppDimensions.spacingM),
          padding: const EdgeInsets.all(AppDimensions.spacingM),
          decoration: BoxDecoration(
            color: isRead ? Colors.white : AppColors.veryfyBlue.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            border: Border.all(
              color: isRead ? AppColors.border : AppColors.veryfyBlue.withValues(alpha: 0.3),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icône
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: (notification['color'] as Color).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                ),
                child: Icon(
                  notification['icon'] as IconData,
                  color: notification['color'] as Color,
                  size: 24,
                ),
              ),
              
              const SizedBox(width: AppDimensions.spacingM),
              
              // Contenu
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification['title'] as String,
                            style: AppTextStyles.titleMedium.copyWith(
                              fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                            ),
                          ),
                        ),
                        if (!isRead)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.veryfyBlue,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.spacingS),
                    Text(
                      notification['message'] as String,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppDimensions.spacingS),
                    Text(
                      notification['time'] as String,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
