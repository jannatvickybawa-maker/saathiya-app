import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:convert';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (e) {
    print("Firebase error: $e");
  }
  runApp(SaathiyaApp());
}

class SaathiyaApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Saathiya',
      theme: ThemeData.dark(),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            return SwipeScreen();
          }
          return SplashScreen();
        },
      ),
    );
  }
}

class SplashScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text("SAATHIYA", style: TextStyle(fontSize: 48, color: Colors.amber, fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            Text("Kya Tum Meri Saathiya Banogi?", style: TextStyle(color: Colors.white70, fontSize: 18)),
            SizedBox(height: 40),
            ElevatedButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => LoginScreen())),
              child: Text("Shuru Karein ❤️"),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.pink, padding: EdgeInsets.symmetric(horizontal: 40, vertical: 15)),
            )
          ],
        ),
      ),
    );
  }
}
class EditProfileScreen extends StatefulWidget {
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final nameCtrl = TextEditingController();
  final ageCtrl = TextEditingController();
  final cityCtrl = TextEditingController();
  final bioCtrl = TextEditingController();
  bool loading = true;
  String photoUrl = '';
  bool loadingPhoto = false;
  
  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
    if (doc.exists) {
      nameCtrl.text = doc['name'] ?? '';
      ageCtrl.text = doc['age']?.toString() ?? '';
      cityCtrl.text = doc['city'] ?? '';
      bioCtrl.text = doc['bio'] ?? '';
      photoUrl = doc['photoUrl'] ?? '';
    }
    setState(() => loading = false);
  }
  Future<void> pickPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    setState(() => loadingPhoto = true);
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final ref = FirebaseStorage.instance.ref().child('profile/$uid.jpg');
      await ref.putFile(File(picked.path));
      photoUrl = await ref.getDownloadURL();
    } catch (e) {
      photoUrl = '';
    }
    setState(() => loadingPhoto = false);
  }
  Future<void> saveProfile() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'name': nameCtrl.text.trim(),
      'age': int.tryParse(ageCtrl.text) ?? 0,
      'city': cityCtrl.text.trim(),
      'bio': bioCtrl.text.trim(),
      'photoUrl': photoUrl,
    }, SetOptions(merge: true));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Meri Profile"), backgroundColor: Colors.pink),
      body: loading ? Center(child: CircularProgressIndicator()) : Padding(
        padding: EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
          children: [
                        Center(
              child: GestureDetector(
                onTap: loadingPhoto ? null : pickPhoto,
                child: CircleAvatar(
                  radius: 50,
                  backgroundColor: Colors.grey[300],
                  backgroundImage: photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                  child: photoUrl.isEmpty ? Icon(Icons.person, size: 50) : null,
                ),
              ),
            ),
            SizedBox(height: 10),
            Text(loadingPhoto ? "Photo upload ho raha hai..." : "Photo ke liye dabao", style: TextStyle(color: Colors.pink)),
            SizedBox(height: 20),
            TextField(controller: nameCtrl, decoration: InputDecoration(labelText: "Naam")),
            TextField(controller: ageCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: "Umar")),
            TextField(controller: cityCtrl, decoration: InputDecoration(labelText: "City")),
            TextField(controller: bioCtrl, decoration: InputDecoration(labelText: "Bio - Apne baare me likho")),
            SizedBox(height: 20),
            ElevatedButton(onPressed: saveProfile, child: Text("Save Karo")),
          ],
        ),
      ),
    );
  }
}
class SwipeScreen extends StatefulWidget {
  @override
  _SwipeScreenState createState() => _SwipeScreenState();
}

class _SwipeScreenState extends State<SwipeScreen> {
  int index = 0;
  List<Map<String, dynamic>> profiles = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    fetchProfiles();
  }

  Future<void> fetchProfiles() async {
    var data = await FirebaseFirestore.instance.collection('users').get();
    setState(() {
      profiles = data.docs.map((d) => d.data()).toList();
      loading = false;
    });
  }
  void next(bool liked) {
  if (liked) {
    showDialog(context: context, builder: (_) => AlertDialog(title: Text("MATCH! ❤️"), content: Text(profiles[index]["name"] + " ne bhi tumhe like kiya!"), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text("OK"))]));
  }
  if (index < profiles.length - 1) {
    setState(() => index++);
  } else {
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => FinishScreen()));
  }
}
  @override
  Widget build(BuildContext context) {
if (loading) {
return Scaffold(body: Center(child: CircularProgressIndicator()));
}
if (profiles.isEmpty) {
  return Scaffold(body: Center(child: Text("Koi profile nahi mila")));
}
    return Scaffold(
    appBar: AppBar(
  title: Text("Saathiya"),
  backgroundColor: Colors.pink,
  actions: [
    IconButton(
  icon: Icon(Icons.person),
  onPressed: () {
    Navigator.push(context, MaterialPageRoute(builder: (_) => EditProfileScreen()));
  },
),
   IconButton(
      icon: Icon(Icons.logout),
      onPressed: () async {
        await FirebaseAuth.instance.signOut();
      },
    )
  ],
),
      body: Center(
        child: Column(
          children: [
            Image.network(profiles[index]["photoUrl"] ?? "https://i.pravatar.cc/400?img=5", height: 400, width: 350),
            Text("${profiles[index]["name"]}, ${profiles[index]["age"]} - ${profiles[index]["city"]}", style: TextStyle(fontSize: 24)),
            Text(profiles[index]["bio"] ?? "", style: TextStyle(fontSize: 18)),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              ElevatedButton(onPressed: () => next(false), child: Text("Pass ❌")),
              SizedBox(width: 20),
              ElevatedButton(onPressed: () => next(true), child: Text("Like ❤️")),
            ])
          ],
        ),
      
    ));
  }
}
class FinishScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text("Profiles Khatam!", style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
            SizedBox(height: 15),
            Text("Abhi ke liye aur profile nahi hai."),
            SizedBox(height: 20),
            ElevatedButton(onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => SwipeScreen())), child: Text("Phir Se Dekho")),
          ],
        ),
      ),
    );
  }
}
class LoginScreen extends StatefulWidget {
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final pass = TextEditingController();
  bool isLogin = true;
  bool loading = false;

  Future<void> submit() async {
    setState(() => loading = true);
    try {
      if (isLogin) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(email: email.text.trim(), password: pass.text.trim());
      } else {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email.text.trim(), password: pass.text.trim());
      }
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => SwipeScreen()));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
    setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(isLogin ? "Login" : "Sign Up")),
      body: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(controller: email, decoration: InputDecoration(labelText: "Email")),
            SizedBox(height: 15),
            TextField(controller: pass, obscureText: true, decoration: InputDecoration(labelText: "Password (6+ letter)")),
            SizedBox(height: 25),
            loading ? CircularProgressIndicator() : ElevatedButton(onPressed: submit, child: Text(isLogin ? "Login Karo" : "Account Banao")),
            TextButton(onPressed: () => setState(() => isLogin = !isLogin), child: Text(isLogin ? "Naya account hai? Sign Up karo" : "Pehle se account hai? Login karo")),
          ],
        ),
      ),
    );
  }
}
