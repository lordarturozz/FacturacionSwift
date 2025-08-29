//
//  EmpresaView.swift
//  Facturacion
//
//  Created by Arturo Roldan sanchez on 05/08/25.
//

import SwiftUI
import PhotosUI // Para seleccionar imagen (logo)

struct EmpresaView: View {
    // MARK: - Estados para los campos del formulario
    @State private var nombre = UserDefaults.standard.string(forKey: "empresa_nombre") ?? ""
    @State private var rfc = UserDefaults.standard.string(forKey: "empresa_rfc") ?? ""
    @State private var direccion = UserDefaults.standard.string(forKey: "empresa_direccion") ?? ""

    // Para el logo
    @State private var logoItem: PhotosPickerItem? = nil
    @State private var logoImage: Image? = nil
    @State private var logoData: Data? = UserDefaults.standard.data(forKey: "empresa_logo") // Guardamos imagen en Data

    // Estado para mostrar alerta de éxito o error
    @State private var alertaMensaje: String = ""
    @State private var mostrarAlerta = false

    var body: some View {
        Form {
            Section(header: Text("Datos de la empresa")) {
                TextField("Nombre", text: $nombre)
                TextField("RFC", text: $rfc)
                TextField("Dirección", text: $direccion)
            }

            Section(header: Text("Logotipo de la empresa")) {
                PhotosPicker(
                    selection: $logoItem,
                    matching: .images,
                    photoLibrary: .shared()
                ) {
                    Label("Seleccionar imagen", systemImage: "photo.on.rectangle")
                        .padding()
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(8)
                }

                // Mostrar vista previa si hay imagen cargada
                if let logoImage = logoImage {
                    logoImage
                        .resizable()
                        .scaledToFit()
                        .frame(height: 120)
                        .cornerRadius(10)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.gray))
                } else if let data = logoData, let uiImage = UIImage(data: data) {
                    // Si no hay imagen en memoria pero sí guardada, la mostramos
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFit()
                        .frame(height: 120)
                        .cornerRadius(10)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.gray))
                }
            }

            // Botón para guardar los datos
            Button("Guardar Empresa") {
                guardarEmpresa()
            }
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .navigationTitle("Empresa")
        .onChange(of: logoItem) { newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self) {
                    logoData = data
                    UserDefaults.standard.set(data, forKey: "empresa_logo") // Guardamos la imagen en UserDefaults
                    if let uiImage = UIImage(data: data) {
                        logoImage = Image(uiImage: uiImage)
                    }
                }
            }
        }
        .alert(isPresented: $mostrarAlerta) {
            Alert(title: Text("Mensaje"), message: Text(alertaMensaje), dismissButton: .default(Text("OK")))
        }
    }

    // Función para guardar datos en UserDefaults
    private func guardarEmpresa() {
        // Validar campos obligatorios
        guard !nombre.trimmingCharacters(in: .whitespaces).isEmpty,
              !rfc.trimmingCharacters(in: .whitespaces).isEmpty else {
            alertaMensaje = "Nombre y RFC son obligatorios."
            mostrarAlerta = true
            return
        }

        // Guardar en UserDefaults
        UserDefaults.standard.set(nombre, forKey: "empresa_nombre")
        UserDefaults.standard.set(rfc, forKey: "empresa_rfc")
        UserDefaults.standard.set(direccion, forKey: "empresa_direccion")

        alertaMensaje = "Datos de la empresa guardados correctamente."
        mostrarAlerta = true
    }
}

#Preview {
    EmpresaView()
}
