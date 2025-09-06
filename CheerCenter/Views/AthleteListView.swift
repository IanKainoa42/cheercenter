import SwiftUI

struct AthleteListView: View {
    @EnvironmentObject var athleteViewModel: AthleteViewModel
    
    var body: some View {
        List {
            ForEach(athleteViewModel.athletes, id: \.id) { athlete in
                HStack {
                    Image(systemName: "person.circle.fill")
                        .font(.title2)
                        .foregroundColor(.blue)
                    
                    Text(athlete.name)
                        .font(.body)
                    
                    Spacer()
                }
                .padding(.vertical, 4)
            }
            .onDelete(perform: deleteAthletes)
        }
        .listStyle(PlainListStyle())
    }
    
    private func deleteAthletes(offsets: IndexSet) {
        for index in offsets {
            athleteViewModel.deleteAthlete(athleteViewModel.athletes[index])
        }
    }
}

#Preview {
    AthleteListView()
        .environmentObject(AthleteViewModel())
}
