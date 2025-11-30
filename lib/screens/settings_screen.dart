import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';

class SettingsScreen extends StatefulWidget {
  @override
  _SettingsScreenState createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final AuthService _authService = AuthService();
  final ChatService _chatService = ChatService();
  
  bool _notificationsEnabled = true;
  bool _showOnlineStatus = true;
  bool _soundEnabled = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Configuración'),
      ),
      body: ListView(
        children: [
          // Sección: Privacidad
          _buildSectionHeader('Privacidad'),
          SwitchListTile(
            title: Text('Mostrar estado en línea'),
            subtitle: Text('Los demás pueden ver cuando estás conectado'),
            value: _showOnlineStatus,
            onChanged: (value) {
              setState(() => _showOnlineStatus = value);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Configuración guardada')),
              );
            },
            secondary: Icon(Icons.visibility, color: Colors.blue),
          ),
          Divider(),

          // Sección: Notificaciones
          _buildSectionHeader('Notificaciones'),
          SwitchListTile(
            title: Text('Notificaciones'),
            subtitle: Text('Recibir notificaciones de mensajes nuevos'),
            value: _notificationsEnabled,
            onChanged: (value) {
              setState(() => _notificationsEnabled = value);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Notificaciones ${value ? 'activadas' : 'desactivadas'}')),
              );
            },
            secondary: Icon(Icons.notifications, color: Colors.blue),
          ),
          SwitchListTile(
            title: Text('Sonido'),
            subtitle: Text('Reproducir sonido al recibir mensajes'),
            value: _soundEnabled,
            onChanged: (value) {
              setState(() => _soundEnabled = value);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Sonido ${value ? 'activado' : 'desactivado'}')),
              );
            },
            secondary: Icon(Icons.volume_up, color: Colors.blue),
          ),
          Divider(),

          // Sección: Chats
          _buildSectionHeader('Chats'),
          ListTile(
            leading: Icon(Icons.delete_sweep, color: Colors.orange),
            title: Text('Eliminar todos los chats'),
            subtitle: Text('Borrar historial de conversaciones'),
            onTap: () => _showDeleteAllChatsDialog(),
          ),
          Divider(),

          // Sección: Cuenta
          _buildSectionHeader('Cuenta'),
          ListTile(
            leading: Icon(Icons.info_outline, color: Colors.blue),
            title: Text('Información de la cuenta'),
            subtitle: Text('Ver detalles de tu cuenta'),
            trailing: Icon(Icons.chevron_right),
            onTap: () => _showAccountInfoDialog(),
          ),
          ListTile(
            leading: Icon(Icons.lock_reset, color: Colors.orange),
            title: Text('Cambiar contraseña'),
            subtitle: Text('Actualizar tu contraseña'),
            trailing: Icon(Icons.chevron_right),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Función próximamente disponible'),
                  backgroundColor: Colors.orange,
                ),
              );
            },
          ),
          ListTile(
            leading: Icon(Icons.delete_forever, color: Colors.red),
            title: Text('Eliminar cuenta'),
            subtitle: Text('Eliminar permanentemente tu cuenta'),
            onTap: () => _showDeleteAccountDialog(),
          ),
          Divider(),

          // Sección: Acerca de
          _buildSectionHeader('Acerca de'),
          ListTile(
            leading: Icon(Icons.info, color: Colors.blue),
            title: Text('Versión'),
            subtitle: Text('1.0.0'),
          ),
          ListTile(
            leading: Icon(Icons.description, color: Colors.blue),
            title: Text('Términos y condiciones'),
            trailing: Icon(Icons.chevron_right),
            onTap: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text('Términos y Condiciones'),
                  content: SingleChildScrollView(
                    child: Text(
                      'Connectly es una aplicación de mensajería instantánea.\n\n'
                      '1. Uso responsable de la aplicación\n'
                      '2. Respeto a los demás usuarios\n'
                      '3. No compartir información sensible\n'
                      '4. Reportar contenido inapropiado\n\n'
                      'Al usar esta app, aceptas estos términos.',
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('Cerrar'),
                    ),
                  ],
                ),
              );
            },
          ),
          ListTile(
            leading: Icon(Icons.privacy_tip, color: Colors.blue),
            title: Text('Política de privacidad'),
            trailing: Icon(Icons.chevron_right),
            onTap: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text('Política de Privacidad'),
                  content: SingleChildScrollView(
                    child: Text(
                      'Tu privacidad es importante para nosotros.\n\n'
                      '• Tus mensajes están protegidos\n'
                      '• No compartimos tu información personal\n'
                      '• Puedes eliminar tu cuenta en cualquier momento\n'
                      '• Los datos se almacenan de forma segura en Firebase\n\n'
                      'Para más información, contáctanos.',
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('Cerrar'),
                    ),
                  ],
                ),
              );
            },
          ),
          SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.blue,
        ),
      ),
    );
  }

  void _showAccountInfoDialog() {
    final currentUser = _authService.currentUser;
    
    showDialog(
      context: context,
      builder: (context) => StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser!.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return AlertDialog(
              content: Center(child: CircularProgressIndicator()),
            );
          }

          final userData = snapshot.data!.data() as Map<String, dynamic>?;
          final name = userData?['name'] ?? 'Usuario';
          final email = userData?['email'] ?? '';
          final friendsCount = (userData?['friends'] as List?)?.length ?? 0;
          final createdAt = userData?['createdAt'] as Timestamp?;

          return AlertDialog(
            title: Text('Información de la Cuenta'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildInfoRow('Nombre', name),
                SizedBox(height: 12),
                _buildInfoRow('Email', email),
                SizedBox(height: 12),
                _buildInfoRow('Amigos', '$friendsCount'),
                SizedBox(height: 12),
                _buildInfoRow(
                  'Miembro desde',
                  createdAt != null
                      ? _formatDate(createdAt.toDate())
                      : 'Desconocido',
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Cerrar'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
        SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final months = [
      'Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun',
      'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  void _showDeleteAllChatsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Eliminar todos los chats'),
        content: Text(
          '¿Estás seguro de que quieres eliminar todos tus chats?\n\n'
          'Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Función próximamente disponible'),
                  backgroundColor: Colors.orange,
                ),
              );
            },
            child: Text(
              'Eliminar',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Eliminar cuenta'),
        content: Text(
          '¿Estás seguro de que quieres eliminar tu cuenta?\n\n'
          'Se eliminarán:\n'
          '• Tu perfil\n'
          '• Todos tus mensajes\n'
          '• Todas tus conexiones\n\n'
          'Esta acción es PERMANENTE y no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Función próximamente disponible'),
                  backgroundColor: Colors.red,
                ),
              );
            },
            child: Text(
              'Eliminar Cuenta',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}