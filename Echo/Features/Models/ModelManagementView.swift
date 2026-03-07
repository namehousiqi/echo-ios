import SwiftUI

/// 模型下载视图
struct ModelDownloadView: View {
    let model: LocalModel
    @ObservedObject var modelManager: ModelManager
    @Environment(\.dismiss) private var dismiss
    
    @State private var downloadProgress: Double = 0
    @State private var isDownloading: Bool = false
    @State private var errorMessage: String?
    @State private var showError: Bool = false
    
    var body: some View {
        NavigationView {
            List {
                // Model Info Section
                Section {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(model.name)
                                .font(.headline)
                            Text(model.parameterSize)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Text(model.fileSizeFormatted)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Text(model.description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    HStack {
                        Text("中文能力")
                        Spacer()
                        HStack(spacing: 2) {
                            ForEach(1...5, id: \.self) { i in
                                Image(systemName: i <= model.chineseLevel ? "star.fill" : "star")
                                    .font(.caption)
                                    .foregroundColor(.yellow)
                            }
                        }
                    }
                } header: {
                    Text("模型信息")
                }
                
                // Download Section
                Section {
                    if model.isDownloaded {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text("已下载")
                        }
                        
                        Button("设为当前模型") {
                            Task {
                                try? await modelManager.setCurrentModel(model)
                                dismiss()
                            }
                        }
                    } else {
                        VStack(spacing: 16) {
                            if isDownloading {
                                // Download Progress
                                VStack(spacing: 8) {
                                    ProgressView(value: downloadProgress) {
                                        Text("下载中...")
                                            .font(.subheadline)
                                    } currentValueLabel: {
                                        Text("\(Int(downloadProgress * 100))%")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    
                                    Text("预计大小: \(model.fileSizeFormatted)")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                .padding()
                                
                                Button("取消下载") {
                                    HuggingFaceService.shared.cancelDownload()
                                    isDownloading = false
                                    downloadProgress = 0
                                }
                                .foregroundColor(.red)
                            } else {
                                Button(action: startDownload) {
                                    HStack {
                                        Image(systemName: "arrow.down.circle")
                                        Text("下载模型")
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.blue)
                                    .foregroundColor(.white)
                                    .cornerRadius(10)
                                }
                            }
                        }
                    }
                } header: {
                    Text("下载")
                }
                
                // Storage Info
                Section {
                    HStack {
                        Text("已使用")
                        Spacer()
                        Text(ByteCountFormatter.string(fromByteCount: modelManager.getUsedStorage(), countStyle: .file))
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Text("最大限制")
                        Spacer()
                        Text(ByteCountFormatter.string(fromByteCount: modelManager.maxStorageBytes, countStyle: .file))
                            .foregroundColor(.secondary)
                    }
                } header: {
                    Text("存储空间")
                }
            }
            .navigationTitle("模型详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") {
                        dismiss()
                    }
                }
            }
            .alert("下载失败", isPresented: $showError) {
                Button("确定", role: .cancel) { }
            } message: {
                Text(errorMessage ?? "未知错误")
            }
        }
    }
    
    private func startDownload() {
        isDownloading = true
        downloadProgress = 0
        errorMessage = nil
        
        Task {
            do {
                try await HuggingFaceService.shared.downloadModel(model) { progress in
                    Task { @MainActor in
                        downloadProgress = progress
                    }
                }
                
                // Refresh model list
                modelManager.loadDownloadedModels()
                
                await MainActor.run {
                    isDownloading = false
                }
            } catch {
                await MainActor.run {
                    isDownloading = false
                    errorMessage = error.localizedDescription
                    showError = true
                }
            }
        }
    }
}

/// 模型管理视图
struct ModelManagementView: View {
    @ObservedObject var modelManager = ModelManager.shared
    @State private var selectedModel: LocalModel?
    @State private var showDownloadSheet = false
    
    var body: some View {
        List {
            // Current Model Section
            if let current = modelManager.currentModel {
                Section {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(current.name)
                                .font(.headline)
                            Text("当前使用")
                                .font(.caption)
                                .foregroundColor(.green)
                        }
                        Spacer()
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    }
                } header: {
                    Text("当前模型")
                }
            }
            
            // Downloaded Models Section
            Section {
                ForEach(modelManager.downloadedModels) { model in
                    ModelRowView(model: model, isCurrent: model.id == modelManager.currentModel?.id)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if model.isDownloaded && model.id != modelManager.currentModel?.id {
                                Task {
                                    try? await modelManager.setCurrentModel(model)
                                }
                            }
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            if model.id != modelManager.currentModel?.id {
                                Button(role: .destructive) {
                                    try? modelManager.deleteModel(model)
                                } label: {
                                    Label("删除", systemImage: "trash")
                                }
                            }
                        }
                }
            } header: {
                Text("已下载模型")
            }
            
            // Available Models Section
            Section {
                ForEach(LocalModel.availableModels.filter { !$0.isDownloaded }) { model in
                    Button {
                        selectedModel = model
                        showDownloadSheet = true
                    } label: {
                        ModelRowView(model: model, isCurrent: false)
                    }
                    .foregroundColor(.primary)
                }
            } header: {
                Text("可用模型")
            }
        }
        .navigationTitle("模型管理")
        .sheet(isPresented: $showDownloadSheet) {
            if let model = selectedModel {
                ModelDownloadView(model: model, modelManager: modelManager)
            }
        }
    }
}

/// 模型行视图
struct ModelRowView: View {
    let model: LocalModel
    let isCurrent: Bool
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(model.name)
                        .font(.headline)
                    if isCurrent {
                        Text("当前")
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.green.opacity(0.2))
                            .foregroundColor(.green)
                            .cornerRadius(4)
                    }
                }
                
                HStack(spacing: 8) {
                    Text(model.parameterSize)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text("•")
                        .foregroundColor(.secondary)
                    
                    Text(model.quantization)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text("•")
                        .foregroundColor(.secondary)
                    
                    Text(model.fileSizeFormatted)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            if !model.isDownloaded {
                Image(systemName: "arrow.down.circle")
                    .foregroundColor(.blue)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Preview

#Preview("Model Management") {
    NavigationView {
        ModelManagementView()
    }
}

#Preview("Model Download") {
    ModelDownloadView(
        model: LocalModel.availableModels[0],
        modelManager: ModelManager.shared
    )
}