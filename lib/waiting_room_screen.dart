import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'queue_provider.dart';
import 'connectivity_service.dart';

class WaitingRoomScreen extends StatefulWidget {
  final String roomId;
  final String roomName;

  const WaitingRoomScreen({
    super.key,
    required this.roomId,
    required this.roomName,
  });

  @override
  State<WaitingRoomScreen> createState() => _WaitingRoomScreenState();
}

class _WaitingRoomScreenState extends State<WaitingRoomScreen> {
  final TextEditingController controller = TextEditingController();
  final TextEditingController searchController = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final qp = context.watch<QueueProvider>();
    final conn = context.watch<ConnectivityService>();

    return Scaffold(
      appBar: AppBar(title: Text(widget.roomName)),
      body: Column(
        children: [
          if (!conn.isOnline)
            Container(
              width: double.infinity,
              color: Colors.redAccent,
              padding: const EdgeInsets.all(8),
              child: const Text(
                '⚠ Offline Mode: data will sync when reconnected.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white),
              ),
            ),

          // Barre de recherche
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: 'Rechercher un client...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                suffixIcon: searchController.text.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    setState(() {
                      searchController.clear();
                    });
                  },
                )
                    : null,
              ),
              onChanged: (value) {
                setState(() {
                  // Le state sera mis à jour pour recréer la liste filtrée
                });
              },
            ),
          ),

          Expanded(
            child: _buildClientList(qp, searchController.text),
          ),

          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    decoration: const InputDecoration(
                      hintText: 'Enter client name',
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final name = controller.text.trim();
                    if (name.isEmpty) return;

                    // Utilisation correcte de read
                    final queueProvider = Provider.of<QueueProvider>(context, listen: false);
                    await queueProvider.addClient(name);

                    controller.clear();
                  },
                  child: const Text('Add'),
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildClientList(QueueProvider qp, String searchQuery) {
    // Filtrer les clients basé sur la recherche
    final filteredClients = qp.clients.where((client) {
      final clientName = client['name']?.toString().toLowerCase() ?? '';
      final query = searchQuery.toLowerCase();
      return clientName.contains(query);
    }).toList();

    if (filteredClients.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_off, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              searchQuery.isEmpty ? 'Aucun client' : 'Aucun client trouvé',
              style: const TextStyle(fontSize: 16, color: Colors.grey),
            ),
            if (searchQuery.isNotEmpty)
              Text(
                'Recherche : "$searchQuery"',
                style: const TextStyle(fontSize: 14, color: Colors.grey),
              ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: filteredClients.length,
      itemBuilder: (_, i) {
        final client = filteredClients[i];
        final clientName = client['name'] ?? 'Unnamed';

        // Mettre en évidence le texte correspondant à la recherche
        final nameWidget = searchQuery.isEmpty
            ? Text(clientName)
            : _buildHighlightedText(clientName, searchQuery);

        return ListTile(
          leading: const Icon(Icons.person),
          title: nameWidget,
          subtitle: Text(
            'Added: ${client['created_at']?.substring(0, 19) ?? ''}',
          ),
          trailing: IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            onPressed: () async {
              // Utilisation correcte de read
              final queueProvider = Provider.of<QueueProvider>(context, listen: false);
              await queueProvider.deleteClient(client['id'].toString());
            },
          ),
        );
      },
    );
  }

  Widget _buildHighlightedText(String text, String query) {
    final textLower = text.toLowerCase();
    final queryLower = query.toLowerCase();

    if (!textLower.contains(queryLower)) {
      return Text(text);
    }

    final matches = <TextSpan>[];
    int start = 0;
    int end;

    while ((end = textLower.indexOf(queryLower, start)) != -1) {
      // Texte avant la correspondance
      if (end > start) {
        matches.add(TextSpan(
          text: text.substring(start, end),
          style: const TextStyle(color: Colors.black),
        ));
      }

      // Texte correspondant (en surbrillance)
      matches.add(TextSpan(
        text: text.substring(end, end + query.length),
        style: const TextStyle(
          color: Colors.blue,
          fontWeight: FontWeight.bold,
        ),
      ));

      start = end + query.length;
    }

    // Texte restant après la dernière correspondance
    if (start < text.length) {
      matches.add(TextSpan(
        text: text.substring(start),
        style: const TextStyle(color: Colors.black),
      ));
    }

    return RichText(
      text: TextSpan(
        style: const TextStyle(
          fontSize: 16,
          color: Colors.black,
        ),
        children: matches,
      ),
    );
  }
}