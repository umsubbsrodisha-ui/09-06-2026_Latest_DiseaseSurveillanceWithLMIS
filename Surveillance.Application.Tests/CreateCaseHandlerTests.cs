using Moq;
using Xunit;
using MediatR;
using Surveillance.Application.Features.Cases.Commands;
using Surveillance.Application.Interfaces.Repositories;
using Surveillance.Application.Interfaces.Services;
using Surveillance.Domain.Entities;
using Surveillance.Domain.Enums;
using System.Collections.Generic;
using System.Threading;
using System.Threading.Tasks;
using Surveillance.Application.DTOs;

namespace Surveillance.Application.Tests
{
    public class CreateCaseHandlerTests
    {
        [Fact]
        public async Task Handle_CreatesCaseAndSendsNotifications_WhenDiseaseIsNotifiable()
        {
            // Arrange
            var mockRepo = new Mock<IRepository>();
            var mockNotification = new Mock<INotificationService>();
            var mockMediator = new Mock<IMediator>();
            var mockGeo = new Mock<IGeocodingService>();
            var mockWard = new Mock<IWardBoundaryService>();

            var disease = new Disease { Id = 1, Name = "TestDisease", IsNotifiable = true };
            mockRepo.Setup(r => r.GetDiseaseByIdAsync(1)).ReturnsAsync(disease);

            mockRepo.Setup(r => r.AddCaseAsync(It.IsAny<CaseRecord>(), It.IsAny<List<int>>(), It.IsAny<List<int>>(), It.IsAny<List<int>>()))
                .ReturnsAsync((CaseRecord c, List<int> s, List<int> st, List<int> lt) => { c.Id = 123; return c; });

            mockGeo.Setup(g => g.GeocodeAsync(It.IsAny<string>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new GeocodingResultDto { Success = false });

            var handler = new CreateCaseHandler(
                mockRepo.Object,
                mockNotification.Object,
                mockMediator.Object,
                mockGeo.Object,
                mockWard.Object);

            var command = new CreateCaseCommand
            {
                PatientName = "John Doe",
                Phone = "9123456789",
                DateOfBirth = System.DateTime.Today.AddYears(-30),
                DiseaseId = 1,
                AddressOfPatient = "Some address",
                OnsetDate = System.DateTime.Today,
                DateReported = System.DateTime.Today,
                UserId = "user1",
                FacilityId = 1,
                SymptomIds = new List<int> { 1 },
                SampleTypeIds = new List<int> { 1 },
                LabTestIds = new List<int> { 1 },
                Gender = "M",
                HouseNoOrStreet = "H1",
                Locality = "Local",
                Ward = "1",
                City = "City",
                District = "District",
                State = "State",
                Pincode = "123456"
            };

            // Act
            var id = await handler.Handle(command, CancellationToken.None);

            // Assert
            Assert.Equal(123, id);
            mockNotification.Verify(n => n.SendFacilityNotification(123, 1, NotificationType.NewCase, It.IsAny<string[]>()) , Times.Once);
            mockNotification.Verify(n => n.SendNotification(123, NotificationType.NewCase), Times.Once);
        }
    }
}
