// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'daily_recap_models.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class DailyRecapDataAdapter extends TypeAdapter<DailyRecapData> {
  @override
  final int typeId = 0;

  @override
  DailyRecapData read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return DailyRecapData(
      date: fields[0] as DateTime,
      summary: fields[1] as String,
      people: (fields[2] as List).cast<String>(),
      projects: (fields[3] as List).cast<ProjectData>(),
      reminders: (fields[4] as List).cast<String>(),
      notes: (fields[5] as List).cast<String>(),
    );
  }

  @override
  void write(BinaryWriter writer, DailyRecapData obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.date)
      ..writeByte(1)
      ..write(obj.summary)
      ..writeByte(2)
      ..write(obj.people)
      ..writeByte(3)
      ..write(obj.projects)
      ..writeByte(4)
      ..write(obj.reminders)
      ..writeByte(5)
      ..write(obj.notes);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DailyRecapDataAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class ProjectDataAdapter extends TypeAdapter<ProjectData> {
  @override
  final int typeId = 1;

  @override
  ProjectData read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ProjectData(
      name: fields[0] as String,
      description: fields[1] as String,
      status: fields[2] as ProjectStatus,
    );
  }

  @override
  void write(BinaryWriter writer, ProjectData obj) {
    writer
      ..writeByte(3)
      ..writeByte(0)
      ..write(obj.name)
      ..writeByte(1)
      ..write(obj.description)
      ..writeByte(2)
      ..write(obj.status);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProjectDataAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class ProjectStatusAdapter extends TypeAdapter<ProjectStatus> {
  @override
  final int typeId = 2;

  @override
  ProjectStatus read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return ProjectStatus.completed;
      case 1:
        return ProjectStatus.inProgress;
      case 2:
        return ProjectStatus.notStarted;
      default:
        return ProjectStatus.completed;
    }
  }

  @override
  void write(BinaryWriter writer, ProjectStatus obj) {
    switch (obj) {
      case ProjectStatus.completed:
        writer.writeByte(0);
        break;
      case ProjectStatus.inProgress:
        writer.writeByte(1);
        break;
      case ProjectStatus.notStarted:
        writer.writeByte(2);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProjectStatusAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
